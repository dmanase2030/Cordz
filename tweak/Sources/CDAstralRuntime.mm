#import "CDAstral.h"
#import "CDSettings.h"
#import "CDFeatures.h"

// Clean-room astral.* shim on top of Pluto 0.14.0 (MIT, fetched pinned by
// scripts/fetch-pluto.sh). Cordz implements the common API surface itself;
// anything outside it records an unsupported-API line for Diagnostics
// instead of failing silently. Sandbox: io/os/http/socket/ffi/wasm are
// never opened, require only loads sibling files from the plugin folder,
// and network goes only to manifest network_hosts with permission granted.

#if defined(CORDZ_HAS_PLUTO) && !defined(CORDZ_NO_PLUTO)
#define CD_PLUTO 1
extern "C" {
#include "lua.h"
#include "lauxlib.h"
#include "lualib.h"
}

// Empty stand-ins for the Pluto libraries excluded from the build, so
// linit.cpp links. The runtime never opens them.
extern "C" {
LUAMOD_API int luaopen_io(lua_State *L) { lua_newtable(L); return 1; }
LUAMOD_API int luaopen_os(lua_State *L) { lua_newtable(L); return 1; }
LUAMOD_API int luaopen_http(lua_State *L) { lua_newtable(L); return 1; }
LUAMOD_API int luaopen_socket(lua_State *L) { lua_newtable(L); return 1; }
LUAMOD_API int luaopen_ffi(lua_State *L) { lua_newtable(L); return 1; }
LUAMOD_API int luaopen_wasm(lua_State *L) { lua_newtable(L); return 1; }
}
#else
#define CD_PLUTO 0
#endif

static NSMutableDictionary<NSString *, id> *CDRunning;
static NSMutableArray<NSString *> *CDUnsupported;
static NSMutableArray<NSString *> *CDMessageActions;

static void CDNoteUnsupported(NSString *api, NSString *pluginID) {
  if (!CDUnsupported) CDUnsupported = [NSMutableArray array];
  NSString *line = [NSString stringWithFormat:@"%@: astral.%@ unsupported",
                      pluginID ?: @"?", api];
  if (![CDUnsupported containsObject:line]) [CDUnsupported addObject:line];
  if (CDUnsupported.count > 60) [CDUnsupported removeObjectAtIndex:0];
  [CDSettings.shared bumpCounter:@"astral.unsupported"];
  NSLog(@"[Cordz] %@", line);
}

NSString *CDRuntimeDescription(void) {
#if CD_PLUTO
  return @"Pluto 0.14.0 (clean-room astral.* shim)";
#else
  return @"unavailable (built with CORDZ_NO_PLUTO=1)";
#endif
}

NSString *CDRuntimeDiagnostics(void) {
  NSMutableString *out = [NSMutableString string];
  [out appendFormat:@"Running plugins: %lu\n",
       (unsigned long)(CDRunning ? CDRunning.count : 0)];
  if (CDMessageActions.count)
    [out appendFormat:@"Registered message actions: %@\n",
         [CDMessageActions componentsJoinedByString:@", "]];
  if (CDUnsupported.count) {
    [out appendString:@"Unsupported API calls:\n"];
    for (NSString *line in CDUnsupported)
      [out appendFormat:@"  %@\n", line];
  }
  return out;
}

#if CD_PLUTO

@interface CDPluginContext : NSObject
@property (nonatomic, strong) CDAstralPlugin *plugin;
@property (nonatomic) lua_State *state;
@property (nonatomic, strong) NSMutableArray<NSTimer *> *timers;
@end
@implementation CDPluginContext
@end

static CDPluginContext *CDContext(lua_State *L) {
  lua_getfield(L, LUA_REGISTRYINDEX, "cordz.context");
  CDPluginContext *ctx = (__bridge CDPluginContext *)lua_touserdata(L, -1);
  lua_pop(L, 1);
  return ctx;
}

static BOOL CDHasPermission(CDPluginContext *ctx, NSString *permission) {
  return [ctx.plugin.permissions containsObject:permission];
}

static void CDPushValue(lua_State *L, id value) {
  if (!value || value == NSNull.null) lua_pushnil(L);
  else if ([value isKindOfClass:NSString.class])
    lua_pushstring(L, [value UTF8String]);
  else if ([value isKindOfClass:NSNumber.class]) {
    if (strcmp([value objCType], @encode(BOOL)) == 0)
      lua_pushboolean(L, [value boolValue]);
    else
      lua_pushnumber(L, [value doubleValue]);
  } else if ([value isKindOfClass:NSArray.class]) {
    lua_createtable(L, (int)[value count], 0);
    NSUInteger i = 1;
    for (id item in value) {
      CDPushValue(L, item);
      lua_rawseti(L, -2, (lua_Integer)i++);
    }
  } else if ([value isKindOfClass:NSDictionary.class]) {
    lua_createtable(L, 0, (int)[value count]);
    for (NSString *key in value) {
      CDPushValue(L, value[key]);
      lua_setfield(L, -2, [key UTF8String]);
    }
  } else {
    lua_pushnil(L);
  }
}

static id CDReadValue(lua_State *L, int index) {
  switch (lua_type(L, index)) {
    case LUA_TSTRING: return @(lua_tostring(L, index) ?: "");
    case LUA_TNUMBER: return @(lua_tonumber(L, index));
    case LUA_TBOOLEAN: return @(lua_toboolean(L, index) != 0);
    case LUA_TTABLE: {
      NSMutableDictionary *dict = [NSMutableDictionary dictionary];
      lua_pushnil(L);
      while (lua_next(L, index < 0 ? index - 1 : index) != 0) {
        NSString *key = lua_type(L, -2) == LUA_TSTRING
            ? @(lua_tostring(L, -2) ?: "") : nil;
        id value = CDReadValue(L, -1);
        if (key && value) dict[key] = value;
        lua_pop(L, 1);
      }
      return dict;
    }
    default: return nil;
  }
}

static NSString *CDStorageKey(CDPluginContext *ctx, NSString *key) {
  return [NSString stringWithFormat:@"cordz.astral.storage.%@.%@",
          ctx.plugin.pluginID, key];
}

// --------------------------------------------------------------- astral.* API

static int CDLuaLog(lua_State *L) {
  CDPluginContext *ctx = CDContext(L);
  NSMutableArray *parts = [NSMutableArray array];
  for (int i = 1; i <= lua_gettop(L); i++) {
    const char *text = lua_tostring(L, i);
    [parts addObject:text ? @(text) : @"nil"];
  }
  NSLog(@"[Cordz:%@] %@", ctx.plugin.pluginID,
        [parts componentsJoinedByString:@" "]);
  return 0;
}

static int CDLuaToast(lua_State *L) {
  const char *text = lua_tostring(L, 1);
  CDShowToast(text ? @(text) : @"");
  return 0;
}

static int CDLuaDialog(lua_State *L) {
  CDPluginContext *ctx = CDContext(L);
  NSString *title = lua_type(L, 1) == LUA_TTABLE
      ? CDReadValue(L, 1)[@"title"] : @(lua_tostring(L, 1) ?: "Cordz");
  NSString *body = lua_type(L, 1) == LUA_TTABLE
      ? CDReadValue(L, 1)[@"body"] : @(lua_tostring(L, 2) ?: "");
  dispatch_async(dispatch_get_main_queue(), ^{
    UIWindow *window = nil;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes)
      if ([scene isKindOfClass:UIWindowScene.class])
        for (UIWindow *w in ((UIWindowScene *)scene).windows)
          if (!w.hidden && w.rootViewController) window = w;
    UIViewController *top = window.rootViewController;
    while (top.presentedViewController) top = top.presentedViewController;
    if (!top) return;
    UIAlertController *alert = [UIAlertController
        alertControllerWithTitle:title ?: ctx.plugin.name
                         message:body ?: @""
                  preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK"
                                              style:UIAlertActionStyleDefault
                                            handler:nil]];
    [top presentViewController:alert animated:YES completion:nil];
  });
  return 0;
}

static int CDLuaMessageAction(lua_State *L) {
  CDPluginContext *ctx = CDContext(L);
  if (!CDHasPermission(ctx, @"ui.message_actions")) {
    CDNoteUnsupported(@"ui.message_actions (permission not granted)",
                      ctx.plugin.pluginID);
    return 0;
  }
  id spec = lua_type(L, 1) == LUA_TTABLE ? CDReadValue(L, 1) : nil;
  NSString *label = [spec isKindOfClass:NSDictionary.class]
      ? (spec[@"label"] ?: spec[@"name"]) : @(lua_tostring(L, 1) ?: @"Action");
  if (!CDMessageActions) CDMessageActions = [NSMutableArray array];
  NSString *entry = [NSString stringWithFormat:@"%@ (%@)", label,
                     ctx.plugin.name];
  if (![CDMessageActions containsObject:entry])
    [CDMessageActions addObject:entry];
  [CDSettings.shared bumpCounter:@"astral.messageActions"];
  return 0;
}

static int CDLuaSettingsGet(lua_State *L) {
  CDPluginContext *ctx = CDContext(L);
  NSString *key = @(luaL_checkstring(L, 1));
  id value = [NSUserDefaults.standardUserDefaults
      objectForKey:CDStorageKey(ctx, [@"settings." stringByAppendingString:key])];
  if (value) CDPushValue(L, value);
  else lua_pushvalue(L, 2);
  return 1;
}

static int CDLuaSettingsSet(lua_State *L) {
  CDPluginContext *ctx = CDContext(L);
  NSString *key = @(luaL_checkstring(L, 1));
  id value = CDReadValue(L, 2);
  NSString *storageKey =
      CDStorageKey(ctx, [@"settings." stringByAppendingString:key]);
  if (value)
    [NSUserDefaults.standardUserDefaults setObject:value forKey:storageKey];
  else
    [NSUserDefaults.standardUserDefaults removeObjectForKey:storageKey];
  return 0;
}

static int CDLuaStorageGet(lua_State *L) {
  CDPluginContext *ctx = CDContext(L);
  if (!CDHasPermission(ctx, @"storage")) {
    CDNoteUnsupported(@"storage.get (permission not granted)",
                      ctx.plugin.pluginID);
    lua_pushnil(L);
    return 1;
  }
  NSString *key = @(luaL_checkstring(L, 1));
  CDPushValue(L, [NSUserDefaults.standardUserDefaults
                     objectForKey:CDStorageKey(ctx, key)]);
  return 1;
}

static int CDLuaStorageSet(lua_State *L) {
  CDPluginContext *ctx = CDContext(L);
  if (!CDHasPermission(ctx, @"storage")) {
    CDNoteUnsupported(@"storage.set (permission not granted)",
                      ctx.plugin.pluginID);
    return 0;
  }
  NSString *key = @(luaL_checkstring(L, 1));
  id value = CDReadValue(L, 2);
  if (value)
    [NSUserDefaults.standardUserDefaults setObject:value
                                            forKey:CDStorageKey(ctx, key)];
  else
    [NSUserDefaults.standardUserDefaults
        removeObjectForKey:CDStorageKey(ctx, key)];
  return 0;
}

static int CDLuaTimeAfter(lua_State *L) {
  CDPluginContext *ctx = CDContext(L);
  double ms = lua_tonumber(L, 1);
  BOOL repeating = lua_toboolean(L, lua_upvalueindex(1)) != 0;
  lua_pushvalue(L, 2);
  int ref = luaL_ref(L, LUA_REGISTRYINDEX);
  __weak CDPluginContext *weakCtx = ctx;
  NSTimer *timer = [NSTimer
      scheduledTimerWithTimeInterval:MAX(ms, 1) / 1000.0 repeats:repeating
                               block:^(__unused NSTimer *t) {
    CDPluginContext *strong = weakCtx;
    if (!strong || !strong.state) return;
    lua_rawgeti(strong.state, LUA_REGISTRYINDEX, ref);
    if (lua_pcall(strong.state, 0, 0, 0) != LUA_OK) {
      NSLog(@"[Cordz:%@] timer error: %s", strong.plugin.pluginID,
            lua_tostring(strong.state, -1) ?: "?");
      lua_pop(strong.state, 1);
    }
    if (!repeating)
      luaL_unref(strong.state, LUA_REGISTRYINDEX, ref);
  }];
  [ctx.timers addObject:timer];
  return 0;
}

static int CDLuaJSONEncode(lua_State *L) {
  id value = CDReadValue(L, 1);
  NSData *data = value ? [NSJSONSerialization dataWithJSONObject:value
                                                         options:0 error:nil]
                       : nil;
  NSString *text = data ? [[NSString alloc] initWithData:data
                                                encoding:NSUTF8StringEncoding]
                        : @"null";
  lua_pushstring(L, [text UTF8String]);
  return 1;
}

static int CDLuaJSONDecode(lua_State *L) {
  const char *text = lua_tostring(L, 1);
  NSData *data = text ? [@(text) dataUsingEncoding:NSUTF8StringEncoding] : nil;
  id value = data ? [NSJSONSerialization JSONObjectWithData:data
                                                    options:0 error:nil]
                  : nil;
  CDPushValue(L, value);
  return 1;
}

static int CDLuaDiscordMe(lua_State *L) {
  CDPluginContext *ctx = CDContext(L);
  CDNoteUnsupported(@"discord.me (no account path in Cordz yet)",
                    ctx.plugin.pluginID);
  lua_pushnil(L);
  return 1;
}

static int CDLuaDiscordFetch(lua_State *L) {
  CDPluginContext *ctx = CDContext(L);
  CDNoteUnsupported(@"discord.fetch (no account path in Cordz yet)",
                    ctx.plugin.pluginID);
  // Call the callback with nil + reason when one was passed, never hang.
  for (int i = 1; i <= lua_gettop(L); i++) {
    if (lua_isfunction(L, i)) {
      lua_pushvalue(L, i);
      lua_pushnil(L);
      lua_pushstring(L, "Cordz cannot reach the Discord API yet");
      lua_pcall(L, 2, 0, 0);
      break;
    }
  }
  return 0;
}

static int CDLuaEventsOn(lua_State *L) {
  CDPluginContext *ctx = CDContext(L);
  const char *event = lua_tostring(L, 1);
  CDNoteUnsupported([NSString stringWithFormat:@"events.on(%s)",
                     event ?: "?"], ctx.plugin.pluginID);
  return 0;
}

static BOOL CDHostAllowed(CDPluginContext *ctx, NSString *host) {
  for (NSString *pattern in ctx.plugin.networkHosts) {
    if ([pattern hasPrefix:@"*."]) {
      NSString *suffix = [pattern substringFromIndex:1]; // ".example.com"
      if ([host hasSuffix:suffix] ||
          [host isEqualToString:[pattern substringFromIndex:2]])
        return YES;
    } else if ([host isEqualToString:pattern]) {
      return YES;
    }
  }
  return NO;
}

static int CDLuaNetFetch(lua_State *L) {
  CDPluginContext *ctx = CDContext(L);
  NSString *urlText = @(luaL_checkstring(L, 1));
  NSURL *url = [NSURL URLWithString:urlText];
  int callbackIndex = 0;
  for (int i = 2; i <= lua_gettop(L); i++)
    if (lua_isfunction(L, i)) callbackIndex = i;
  int callbackRef = LUA_NOREF;
  if (callbackIndex) {
    lua_pushvalue(L, callbackIndex);
    callbackRef = luaL_ref(L, LUA_REGISTRYINDEX);
  }
  void (^finish)(NSString *, NSString *) = ^(NSString *body, NSString *error) {
    if (callbackRef == LUA_NOREF || !ctx.state) return;
    dispatch_async(dispatch_get_main_queue(), ^{
      if (!ctx.state) return;
      lua_rawgeti(ctx.state, LUA_REGISTRYINDEX, callbackRef);
      if (body) lua_pushstring(ctx.state, [body UTF8String]);
      else lua_pushnil(ctx.state);
      if (error) lua_pushstring(ctx.state, [error UTF8String]);
      else lua_pushnil(ctx.state);
      lua_pcall(ctx.state, 2, 0, 0);
      luaL_unref(ctx.state, LUA_REGISTRYINDEX, callbackRef);
    });
  };
  if (!CDHasPermission(ctx, @"network") || !url.host ||
      !CDHostAllowed(ctx, url.host)) {
    CDNoteUnsupported([NSString stringWithFormat:
        @"net.fetch(%@) not in manifest network_hosts", url.host ?: urlText],
        ctx.plugin.pluginID);
    finish(nil, @"host not allowed by plugin manifest");
    return 0;
  }
  [[[NSURLSession sharedSession]
      dataTaskWithURL:url
      completionHandler:^(NSData *data, NSURLResponse *response,
                          NSError *error) {
    if (error || !data) {
      finish(nil, error.localizedDescription ?: @"network error");
    } else {
      finish([[NSString alloc] initWithData:data
                                   encoding:NSUTF8StringEncoding] ?: @"",
             nil);
    }
  }] resume];
  return 0;
}

static int CDLuaRequire(lua_State *L) {
  CDPluginContext *ctx = CDContext(L);
  NSString *name = @(luaL_checkstring(L, 1));
  if ([name containsString:@".."] || [name hasPrefix:@"/"]) {
    lua_pushnil(L);
    lua_pushstring(L, "require is limited to the plugin folder");
    return 2;
  }
  NSString *path = [[ctx.plugin.directory
      stringByAppendingPathComponent:name]
      stringByAppendingPathExtension:@"lua"];
  NSString *source = [NSString stringWithContentsOfFile:path
                                               encoding:NSUTF8StringEncoding
                                                  error:nil];
  if (!source) {
    lua_pushnil(L);
    lua_pushfstring(L, "no module %s in plugin folder", [name UTF8String]);
    return 2;
  }
  if (luaL_loadbuffer(L, [source UTF8String], source.length,
                      [[@"@" stringByAppendingString:path] UTF8String]) != LUA_OK)
    return lua_error(L);
  if (lua_pcall(L, 0, 1, 0) != LUA_OK) {
    const char *message = lua_tostring(L, -1);
    lua_pop(L, 1);
    lua_pushnil(L);
    lua_pushstring(L, message ?: "module error");
    return 2;
  }
  return 1;
}

static int CDLuaUnsupportedIndex(lua_State *L) {
  CDPluginContext *ctx = CDContext(L);
  const char *key = lua_tostring(L, 2);
  NSString *path = @"?";
  lua_getfield(L, 1, "__cordz_path");
  if (lua_isstring(L, -1)) path = @(lua_tostring(L, -1));
  lua_pop(L, 1);
  CDNoteUnsupported([NSString stringWithFormat:@"%@.%s", path, key ?: "?"],
                    ctx.plugin.pluginID);
  // Return a callable no-op table so chained calls degrade, not crash.
  lua_newtable(L);
  lua_newtable(L);
  lua_pushstring(L, [[NSString stringWithFormat:@"%@.%s", path, key ?: "?"]
                         UTF8String]);
  lua_setfield(L, -2, "__cordz_path");
  lua_pushcfunction(L, CDLuaUnsupportedIndex);
  lua_setfield(L, -2, "__index");
  lua_pushcclosure(L, [](lua_State *inner) -> int {
    lua_pushnil(inner);
    return 1;
  }, 0);
  lua_setfield(L, -2, "__call");
  lua_setmetatable(L, -2);
  return 1;
}

static void CDSetFunc(lua_State *L, const char *name, lua_CFunction fn) {
  lua_pushcfunction(L, fn);
  lua_setfield(L, -2, name);
}

static void CDInstallAstralTable(lua_State *L) {
  lua_newtable(L); // astral
  CDSetFunc(L, "log", CDLuaLog);

  lua_newtable(L); // astral.ui
  CDSetFunc(L, "toast", CDLuaToast);
  CDSetFunc(L, "dialog", CDLuaDialog);
  CDSetFunc(L, "message_action", CDLuaMessageAction);
  lua_setfield(L, -2, "ui");

  lua_newtable(L); // astral.settings
  CDSetFunc(L, "get", CDLuaSettingsGet);
  CDSetFunc(L, "set", CDLuaSettingsSet);
  CDSetFunc(L, "register", CDLuaSettingsSet);
  CDSetFunc(L, "define", CDLuaSettingsSet);
  lua_setfield(L, -2, "settings");

  lua_newtable(L); // astral.storage
  CDSetFunc(L, "get", CDLuaStorageGet);
  CDSetFunc(L, "set", CDLuaStorageSet);
  lua_setfield(L, -2, "storage");

  lua_newtable(L); // astral.time
  lua_pushboolean(L, 0);
  lua_pushcclosure(L, CDLuaTimeAfter, 1);
  lua_setfield(L, -2, "after");
  lua_pushboolean(L, 1);
  lua_pushcclosure(L, CDLuaTimeAfter, 1);
  lua_setfield(L, -2, "every");
  lua_setfield(L, -2, "time");

  lua_newtable(L); // astral.json
  CDSetFunc(L, "encode", CDLuaJSONEncode);
  CDSetFunc(L, "decode", CDLuaJSONDecode);
  lua_setfield(L, -2, "json");

  lua_newtable(L); // astral.discord
  CDSetFunc(L, "me", CDLuaDiscordMe);
  CDSetFunc(L, "fetch", CDLuaDiscordFetch);
  lua_setfield(L, -2, "discord");

  lua_newtable(L); // astral.events
  CDSetFunc(L, "on", CDLuaEventsOn);
  CDSetFunc(L, "subscribe", CDLuaEventsOn);
  lua_setfield(L, -2, "events");

  lua_newtable(L); // astral.net
  CDSetFunc(L, "fetch", CDLuaNetFetch);
  CDSetFunc(L, "get", CDLuaNetFetch);
  lua_setfield(L, -2, "net");

  lua_newtable(L); // astral.gateway (recorded unsupported)
  CDSetFunc(L, "on", CDLuaEventsOn);
  CDSetFunc(L, "subscribe", CDLuaEventsOn);
  lua_setfield(L, -2, "gateway");

  // Unsupported astral.* access is recorded, never silent.
  lua_newtable(L);
  lua_pushstring(L, "");
  lua_setfield(L, -2, "__cordz_path");
  lua_pushcfunction(L, CDLuaUnsupportedIndex);
  lua_setfield(L, -2, "__index");
  lua_setmetatable(L, -2);

  lua_setglobal(L, "astral");
}

BOOL CDRuntimeStartPlugin(CDAstralPlugin *plugin, NSString **errorMessage) {
  if (!CDRunning) CDRunning = [NSMutableDictionary dictionary];
  CDRuntimeStopPlugin(plugin.pluginID);
  NSString *mainPath = [plugin.directory
      stringByAppendingPathComponent:@"main.lua"];
  NSString *source = [NSString stringWithContentsOfFile:mainPath
                                               encoding:NSUTF8StringEncoding
                                                  error:nil];
  if (!source) {
    if (errorMessage)
      *errorMessage = @"Plugin has no readable main.lua.";
    return NO;
  }
  lua_State *L = luaL_newstate();
  if (!L) {
    if (errorMessage) *errorMessage = @"Could not start the Pluto runtime.";
    return NO;
  }
  // Selected safe libraries only: no package/io/os/http/socket/ffi/wasm.
  uint64_t libs = (1ULL << 0)   // base
                | (1ULL << 2)   // coroutine
                | (1ULL << 5)   // math
                | (1ULL << 7)   // string
                | (1ULL << 8)   // table
                | (1ULL << 9)   // utf8
                | (1ULL << 10)  // crypto
                | (1ULL << 11)  // json
                | (1ULL << 13)  // base64
                | (1ULL << 21)  // bigint
                | (1ULL << 22)  // xml
                | (1ULL << 23)  // regex
                | (1ULL << 25)  // canvas
                | (1ULL << 26)  // buffer
                | (1ULL << 28); // base58
  luaL_openselectedlibs(L, libs, 0);
  for (const char *global : {"io", "os", "http", "socket", "ffi", "wasm",
                             "package", "dofile", "loadfile", "debug"}) {
    lua_pushnil(L);
    lua_setglobal(L, global);
  }
  CDPluginContext *ctx = [CDPluginContext new];
  ctx.plugin = plugin;
  ctx.state = L;
  ctx.timers = [NSMutableArray array];
  lua_pushlightuserdata(L, (__bridge void *)ctx);
  lua_setfield(L, LUA_REGISTRYINDEX, "cordz.context");
  CDInstallAstralTable(L);
  lua_pushcfunction(L, CDLuaRequire);
  lua_setglobal(L, "require");

  NSString *chunkName = [@"@" stringByAppendingString:mainPath];
  if (luaL_loadbuffer(L, [source UTF8String], source.length,
                      [chunkName UTF8String]) != LUA_OK ||
      lua_pcall(L, 0, 0, 0) != LUA_OK) {
    const char *message = lua_tostring(L, -1);
    if (errorMessage)
      *errorMessage = [NSString stringWithFormat:@"Plugin error: %s",
                         message ?: "unknown"];
    CDNoteUnsupported([NSString stringWithFormat:@"load: %s",
                       message ?: "unknown"], plugin.pluginID);
    lua_close(L);
    return NO;
  }
  CDRunning[plugin.pluginID] = ctx;
  [CDSettings.shared bumpCounter:@"astral.running"];
  return YES;
}

void CDRuntimeStopPlugin(NSString *pluginID) {
  CDPluginContext *ctx = CDRunning[pluginID];
  if (!ctx) return;
  for (NSTimer *timer in ctx.timers) [timer invalidate];
  if (ctx.state) {
    lua_close(ctx.state);
    ctx.state = NULL;
  }
  [CDRunning removeObjectForKey:pluginID];
}

#else // no Pluto

BOOL CDRuntimeStartPlugin(CDAstralPlugin *plugin, NSString **errorMessage) {
  CDNoteUnsupported(@"runtime (built without Pluto)", plugin.pluginID);
  if (errorMessage)
    *errorMessage = @"This Cordz build has no Pluto runtime "
                    @"(CORDZ_NO_PLUTO=1), so astral plugins cannot run yet.";
  return NO;
}

void CDRuntimeStopPlugin(NSString *pluginID) {
  [CDRunning removeObjectForKey:pluginID];
}

#endif
