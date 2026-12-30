#import "CDFeatures.h"
#import "CDData.h"
#import "CDMods.h"
#import <AVFoundation/AVFoundation.h>
#import "CDSettings.h"
#import <AVKit/AVKit.h>
#import <objc/runtime.h>

// Defensive feature layer. Every hook is shape-guarded and isolated in its
// own try/catch: a missing Discord class, label, or view is a silent no-op
// with a Diagnostics counter, never a crash. Mods default OFF.

static BOOL CDInstalled;
static BOOL CDSafeMode;
static NSInteger CDStage;
static BOOL CDMenuOpen;
static NSMutableDictionary<NSString *, NSNumber *> *CDHookState;
static UILabel *CDCounterLabel;
static NSMutableArray<NSString *> *CDLogLines;

static void CDLog(NSString *line) {
  if (!CDLogLines) CDLogLines = [NSMutableArray array];
  [CDLogLines addObject:line];
  if (CDLogLines.count > 40) [CDLogLines removeObjectAtIndex:0];
  NSLog(@"[Cordz] %@", line);
}

static BOOL CDOn(NSString *modID) {
  return !CDSafeMode && [CDSettings.shared modEnabled:modID];
}

void CDShowToast(NSString *message) {
  dispatch_async(dispatch_get_main_queue(), ^{
    UIWindow *window = nil;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
      if ([scene isKindOfClass:UIWindowScene.class] &&
          scene.activationState == UISceneActivationStateForegroundActive) {
        for (UIWindow *candidate in ((UIWindowScene *)scene).windows)
          if (!candidate.hidden && candidate.windowLevel == UIWindowLevelNormal)
            window = candidate;
      }
    }
    if (!window) return;
    UILabel *toast = [UILabel new];
    toast.text = message;
    toast.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    toast.textColor = UIColor.whiteColor;
    toast.backgroundColor = [UIColor colorWithWhite:0.08 alpha:0.92];
    toast.textAlignment = NSTextAlignmentCenter;
    toast.numberOfLines = 0;
    toast.layer.cornerRadius = 14;
    toast.clipsToBounds = YES;
    CGFloat width = MIN(window.bounds.size.width - 48, 340);
    CGSize fit = [toast sizeThatFits:CGSizeMake(width - 24, 200)];
    toast.frame = CGRectMake((window.bounds.size.width - width) / 2,
                             window.bounds.size.height - fit.height - 110,
                             width, fit.height + 20);
    [window addSubview:toast];
    [UIView animateWithDuration:0.35 delay:2.2 options:0
        animations:^{ toast.alpha = 0; }
        completion:^(__unused BOOL done) { [toast removeFromSuperview]; }];
  });
}

// ---------------------------------------------------------------- safe mode

void CDFeaturesArmSafeMode(void) {
  // Constructor-time: persist the launch marker first, install nothing.
  NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
  BOOL previousDied = [defaults boolForKey:@"cordz.launch.inProgress"];
  CDSafeMode = previousDied || [defaults boolForKey:@"cordz.safeMode.force"];
  [defaults setBool:YES forKey:@"cordz.launch.inProgress"];
  [defaults synchronize];
  // A launch that survives 20 seconds is a clean launch.
  dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 20 * NSEC_PER_SEC),
                 dispatch_get_main_queue(), ^{
    [NSUserDefaults.standardUserDefaults
        setBool:NO forKey:@"cordz.launch.inProgress"];
  });
  CDLog(CDSafeMode ? @"safe mode armed: hooks paused this launch"
                   : @"safe mode armed: previous launch clean");
}

BOOL CDFeaturesSafeMode(void) { return CDSafeMode; }
NSInteger CDFeaturesStage(void) { return CDStage; }
void CDFeaturesMenuOpened(void) { CDMenuOpen = YES; }
void CDFeaturesMenuClosed(void) {
  CDMenuOpen = NO;
  CDFeaturesApply();
}

// ------------------------------------------------------- outgoing transforms

static NSString *CDStripTracking(NSString *text) {
  // ClearURLs: drop known tracking query parameters from links in text.
  static NSArray<NSString *> *params;
  static dispatch_once_t once;
  dispatch_once(&once, ^{
    params = @[ @"utm_source", @"utm_medium", @"utm_campaign", @"utm_term",
                @"utm_content", @"fbclid", @"gclid", @"igshid", @"si",
                @"feature", @"ref_src", @"mc_cid", @"mc_eid" ];
  });
  NSMutableString *result = [text mutableCopy];
  for (NSString *param in params) {
    NSString *pattern = [NSString
        stringWithFormat:@"([?&])%@=[^&\\s]*&?", param];
    NSRegularExpression *regex =
        [NSRegularExpression regularExpressionWithPattern:pattern
                                                  options:0 error:nil];
    [regex replaceMatchesInString:result options:0
                            range:NSMakeRange(0, result.length)
                     withTemplate:@"$1"];
  }
  [result replaceOccurrencesOfString:@"?&" withString:@"?"
                             options:0 range:NSMakeRange(0, result.length)];
  if ([result hasSuffix:@"?"] || [result hasSuffix:@"&"])
    [result deleteCharactersInRange:NSMakeRange(result.length - 1, 1)];
  return result;
}

static NSString *CDApplyTextRules(NSString *text, NSString *rulesText) {
  NSString *result = text;
  for (NSString *line in [rulesText componentsSeparatedByString:@"\n"]) {
    NSRange eq = [line rangeOfString:@"="];
    if (eq.location == NSNotFound || eq.location == 0) continue;
    NSString *find = [line substringToIndex:eq.location];
    NSString *replace = [line substringFromIndex:eq.location + 1];
    result = [result stringByReplacingOccurrencesOfString:find
                                               withString:replace];
  }
  return result;
}

static NSString *CDExpandCommands(NSString *text) {
  // CustomCommands: a message that is exactly /name expands to its text.
  if (![text hasPrefix:@"/"]) return text;
  NSString *name = [[text substringFromIndex:1]
      componentsSeparatedByString:@" "][0];
  NSString *rules = [CDSettings.shared stringForKey:@"cordz.mod.custom-commands.rules"];
  for (NSString *line in [rules componentsSeparatedByString:@"\n"]) {
    NSRange eq = [line rangeOfString:@"="];
    if (eq.location == NSNotFound) continue;
    NSString *key = [[line substringToIndex:eq.location]
        stringByTrimmingCharactersInSet:
            NSCharacterSet.whitespaceCharacterSet];
    if ([key isEqualToString:name] ||
        [key isEqualToString:[@"/" stringByAppendingString:name]]) {
      NSString *rest = text.length > name.length + 1
          ? [text substringFromIndex:name.length + 2] : @"";
      NSString *expanded = [[line substringFromIndex:eq.location + 1]
          stringByTrimmingCharactersInSet:
              NSCharacterSet.whitespaceCharacterSet];
      return rest.length ? [expanded stringByAppendingFormat:@" %@", rest]
                         : expanded;
    }
  }
  return text;
}

static NSString *CDTransformOutgoing(NSString *content) {
  NSString *result = content;
  if (CDOn(@"custom-commands")) {
    NSString *next = CDExpandCommands(result);
    if (![next isEqualToString:result])
      [CDSettings.shared bumpCounter:@"custom-commands.fired"];
    result = next;
  }
  if (CDOn(@"text-replace")) {
    NSString *next = CDApplyTextRules(
        result, [CDSettings.shared stringForKey:@"cordz.mod.text-replace.rules"]);
    if (![next isEqualToString:result])
      [CDSettings.shared bumpCounter:@"text-replace.fired"];
    result = next;
  }
  if (CDOn(@"clear-urls")) {
    NSString *next = CDStripTracking(result);
    if (![next isEqualToString:result])
      [CDSettings.shared bumpCounter:@"clear-urls.fired"];
    result = next;
  }
  if (CDOn(@"send-timestamps") &&
      ([result containsString:@"{time}"] || [result containsString:@"{date}"])) {
    long long epoch = (long long)[NSDate.date timeIntervalSince1970];
    result = [result stringByReplacingOccurrencesOfString:@"{time}"
        withString:[NSString stringWithFormat:@"<t:%lld:t>", epoch]];
    result = [result stringByReplacingOccurrencesOfString:@"{date}"
        withString:[NSString stringWithFormat:@"<t:%lld:D>", epoch]];
    [CDSettings.shared bumpCounter:@"send-timestamps.fired"];
  }
  if (CDOn(@"silent-message-toggle")) {
    BOOL always = [CDSettings.shared
        boolForKey:@"cordz.mod.silent-message-toggle.always"];
    if (always && ![result hasPrefix:@"@silent "]) {
      result = [@"@silent " stringByAppendingString:result];
      [CDSettings.shared bumpCounter:@"silent-message-toggle.fired"];
    }
  }
  result = CDModsTransformOutgoing(result, nil);
  return result;
}

static NSData *CDRewriteMessageBody(NSData *body) {
  if (!body.length || body.length > 1024 * 1024) return body;
  NSDictionary *json = [NSJSONSerialization JSONObjectWithData:body
                                                       options:0 error:nil];
  if (![json isKindOfClass:NSDictionary.class]) return body;
  NSMutableDictionary *mutable = [json mutableCopy];
  BOOL changed = NO;
  NSString *content = mutable[@"content"];
  if ([content isKindOfClass:NSString.class]) {
    NSString *next = CDTransformOutgoing(content);
    if (![next isEqualToString:content]) {
      mutable[@"content"] = next;
      changed = YES;
    }
  }
  if (CDOn(@"no-reply-mention") && mutable[@"message_reference"]) {
    NSMutableDictionary *mentions =
        [mutable[@"allowed_mentions"] isKindOfClass:NSDictionary.class]
            ? [mutable[@"allowed_mentions"] mutableCopy]
            : [NSMutableDictionary dictionary];
    mentions[@"replied_user"] = @NO;
    mutable[@"allowed_mentions"] = mentions;
    changed = YES;
    [CDSettings.shared bumpCounter:@"no-reply-mention.fired"];
  }
  if (!changed) return body;
  NSData *next = [NSJSONSerialization dataWithJSONObject:mutable
                                                 options:0 error:nil];
  return next ?: body;
}

static NSData *CDAnonymiseMultipart(NSData *body) {
  // AnonymiseFileNames: rewrite filename="..." in small multipart uploads.
  if (!body.length || body.length > 25 * 1024 * 1024) return body;
  NSString *text = [[NSString alloc] initWithData:body
                                         encoding:NSISOLatin1StringEncoding];
  if (!text || ![text containsString:@"filename=\""]) return body;
  NSRegularExpression *regex = [NSRegularExpression
      regularExpressionWithPattern:@"filename=\"([^\"]*)\"" options:0
                             error:nil];
  __block BOOL changed = NO;
  NSMutableString *result = [text mutableCopy];
  NSArray *matches = [regex matchesInString:text options:0
                                      range:NSMakeRange(0, text.length)];
  for (NSTextCheckingResult *match in matches.reverseObjectEnumerator) {
    NSString *name = [text substringWithRange:[match rangeAtIndex:1]];
    NSString *ext = name.pathExtension;
    NSString *random = [NSUUID.UUID.UUIDString
        stringByReplacingOccurrencesOfString:@"-" withString:@""];
    NSString *replacement = ext.length
        ? [NSString stringWithFormat:@"filename=\"%@.%@\"",
              [random substringToIndex:12].lowercaseString, ext]
        : [NSString stringWithFormat:@"filename=\"%@\"",
              [random substringToIndex:12].lowercaseString];
    [result replaceCharactersInRange:match.range withString:replacement];
    changed = YES;
  }
  if (!changed) return body;
  [CDSettings.shared bumpCounter:@"anonymise-file-names.fired"];
  return [result dataUsingEncoding:NSISOLatin1StringEncoding] ?: body;
}

static NSURLRequest *CDRewriteRequest(NSURLRequest *request) {
  request = CDModsRewriteRequest(request);
  NSString *url = request.URL.absoluteString ?: @"";
  BOOL isDiscordAPI = [url containsString:@"discord.com/api"] ||
                      [url containsString:@"discordapp.com/api"];
  if (!isDiscordAPI || ![request.HTTPMethod isEqualToString:@"POST"])
    return request;
  BOOL isMessage = [url containsString:@"/messages"];
  BOOL isUpload = [url containsString:@"/attachments"] || isMessage;
  if (!isMessage && !isUpload) return request;
  NSData *body = request.HTTPBody;
  if (!body.length) return request;
  NSData *next = body;
  @try {
    if (isMessage) next = CDRewriteMessageBody(next);
    if (CDOn(@"anonymise-file-names")) next = CDAnonymiseMultipart(next);
  } @catch (NSException *e) {
    CDLog([NSString stringWithFormat:@"request rewrite failed: %@", e.reason]);
    return request;
  }
  if ([next isEqualToData:body]) return request;
  NSMutableURLRequest *mutable = [request mutableCopy];
  mutable.HTTPBody = next;
  [mutable setValue:[NSString stringWithFormat:@"%lu", (unsigned long)next.length]
      forHTTPHeaderField:@"Content-Length"];
  return mutable;
}

// ------------------------------------------------------------ swizzle helper

static BOOL CDSwizzle(Class cls, SEL original, SEL replacement) {
  if (!cls) return NO;
  Method orig = class_getInstanceMethod(cls, original);
  Method repl = class_getInstanceMethod(cls, replacement);
  if (!orig || !repl) return NO;
  if (class_addMethod(cls, original, method_getImplementation(repl),
                      method_getTypeEncoding(repl))) {
    class_replaceMethod(cls, replacement, method_getImplementation(orig),
                        method_getTypeEncoding(orig));
  } else {
    method_exchangeImplementations(orig, repl);
  }
  return YES;
}

@interface NSURLSession (Cordz)
- (NSURLSessionDataTask *)cd_dataTaskWithRequest:(NSURLRequest *)request
                               completionHandler:(void (^)(NSData *, NSURLResponse *, NSError *))handler;
- (NSURLSessionDataTask *)cd_dataTaskWithURL:(NSURL *)url
                           completionHandler:(void (^)(NSData *, NSURLResponse *, NSError *))handler;
- (NSURLSessionUploadTask *)cd_uploadTaskWithRequest:(NSURLRequest *)request
                                            fromData:(NSData *)bodyData
                                   completionHandler:(void (^)(NSData *, NSURLResponse *, NSError *))handler;
- (NSURLSessionWebSocketTask *)cd_webSocketTaskWithURL:(NSURL *)url;
- (NSURLSessionWebSocketTask *)cd_webSocketTaskWithRequest:(NSURLRequest *)request;
@end

static void (^CDWrapCompletion(NSURLRequest *request,
    void (^handler)(NSData *, NSURLResponse *, NSError *)))(NSData *, NSURLResponse *, NSError *) {
  NSTimeInterval startedAt = NSDate.date.timeIntervalSince1970;
  return ^(NSData *data, NSURLResponse *response, NSError *error) {
    if (!CDSafeMode) {
      @try { CDModsObserveResponse(request, data, response, error, startedAt); }
      @catch (NSException *e) { CDLog(e.reason ?: @"observe failed"); }
    }
    if (handler) handler(data, response, error);
  };
}

@implementation NSURLSession (Cordz)
- (NSURLSessionDataTask *)cd_dataTaskWithRequest:(NSURLRequest *)request
                               completionHandler:(void (^)(NSData *, NSURLResponse *, NSError *))handler {
  NSURLRequest *next = CDSafeMode ? request : CDRewriteRequest(request);
  return [self cd_dataTaskWithRequest:next
                    completionHandler:CDWrapCompletion(next, handler)];
}
- (NSURLSessionDataTask *)cd_dataTaskWithURL:(NSURL *)url
                           completionHandler:(void (^)(NSData *, NSURLResponse *, NSError *))handler {
  NSURLRequest *request = [NSURLRequest requestWithURL:url];
  NSURLRequest *next = CDSafeMode ? request : CDRewriteRequest(request);
  if ([next.URL isEqual:url])
    return [self cd_dataTaskWithURL:url
                  completionHandler:CDWrapCompletion(next, handler)];
  return [self cd_dataTaskWithRequest:next
                    completionHandler:CDWrapCompletion(next, handler)];
}
- (NSURLSessionUploadTask *)cd_uploadTaskWithRequest:(NSURLRequest *)request
                                            fromData:(NSData *)bodyData
                                   completionHandler:(void (^)(NSData *, NSURLResponse *, NSError *))handler {
  NSURLRequest *next = CDSafeMode ? request : CDRewriteRequest(request);
  NSData *nextBody = bodyData;
  if (!CDSafeMode && [CDSettings.shared modEnabled:@"anonymise-file-names"])
    nextBody = CDAnonymiseMultipart(bodyData);
  return [self cd_uploadTaskWithRequest:next fromData:nextBody
                      completionHandler:CDWrapCompletion(next, handler)];
}
- (NSURLSessionWebSocketTask *)cd_webSocketTaskWithURL:(NSURL *)url {
  NSURLSessionWebSocketTask *task = [self cd_webSocketTaskWithURL:url];
  if ([url.host containsString:@"discord"]) CDModsCaptureGatewayTask(task);
  return task;
}
- (NSURLSessionWebSocketTask *)cd_webSocketTaskWithRequest:(NSURLRequest *)request {
  NSURLSessionWebSocketTask *task = [self cd_webSocketTaskWithRequest:request];
  if ([request.URL.host containsString:@"discord"])
    CDModsCaptureGatewayTask(task);
  return task;
}
@end

@interface NSURLSessionWebSocketTask (Cordz)
- (void)cd_sendMessage:(NSURLSessionWebSocketMessage *)message
     completionHandler:(void (^)(NSError *))handler;
- (void)cd_receiveMessageWithCompletionHandler:
    (void (^)(NSURLSessionWebSocketMessage *, NSError *))handler;
@end

@implementation NSURLSessionWebSocketTask (Cordz)
- (void)cd_sendMessage:(NSURLSessionWebSocketMessage *)message
     completionHandler:(void (^)(NSError *))handler {
  if (!CDSafeMode && message.string &&
      !CDModsObserveGatewaySend(message.string)) {
    if (handler) handler(nil);
    return;
  }
  [self cd_sendMessage:message completionHandler:handler];
}
- (void)cd_receiveMessageWithCompletionHandler:
    (void (^)(NSURLSessionWebSocketMessage *, NSError *))handler {
  [self cd_receiveMessageWithCompletionHandler:
      ^(NSURLSessionWebSocketMessage *message, NSError *error) {
    if (!CDSafeMode && message.string)
      CDModsObserveGatewayReceive(message.string);
    if (handler) handler(message, error);
  }];
}
@end

@interface AVAudioPlayer (Cordz)
- (BOOL)cd_play;
@end

@implementation AVAudioPlayer (Cordz)
- (BOOL)cd_play {
  // OnePingPerDM: short notification sounds at most once per burst window.
  if (!CDSafeMode && [CDSettings.shared modEnabled:@"one-ping-per-dm"] &&
      self.duration > 0 && self.duration < 3.0) {
    static NSDate *lastPing;
    if (lastPing && -lastPing.timeIntervalSinceNow < 8.0) {
      [CDSettings.shared bumpCounter:@"one-ping-per-dm.fired"];
      return NO;
    }
    lastPing = NSDate.date;
  }
  return [self cd_play];
}
@end

@interface UIWindow (Cordz)
- (void)cd_motionEnded:(UIEventSubtype)motion withEvent:(UIEvent *)event;
@end

@implementation UIWindow (Cordz)
- (void)cd_motionEnded:(UIEventSubtype)motion withEvent:(UIEvent *)event {
  if (motion == UIEventSubtypeMotionShake) {
    [[NSNotificationCenter defaultCenter]
        postNotificationName:@"cordz.openMenu" object:nil];
  }
  [self cd_motionEnded:motion withEvent:event];
}
@end

// ------------------------------------------------------------------- scans

static void CDWalkViews(UIView *view, NSInteger depth,
                        void (^block)(UIView *)) {
  if (!view || depth > 14) return;
  block(view);
  for (UIView *sub in view.subviews) CDWalkViews(sub, depth + 1, block);
}

static UIWindow *CDKeyWindow(void) {
  for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
    if ([scene isKindOfClass:UIWindowScene.class] &&
        scene.activationState == UISceneActivationStateForegroundActive) {
      for (UIWindow *window in ((UIWindowScene *)scene).windows)
        if (!window.hidden && window.windowLevel == UIWindowLevelNormal)
          return window;
    }
  }
  return nil;
}

static void CDScanApply(void) {
  if (CDSafeMode || CDMenuOpen) return;
  UIWindow *window = CDKeyWindow();
  if (!window) return;
  BOOL theme = CDOn(@"client-theme");
  BOOL noPending = CDOn(@"no-pending-count");
  BOOL noTyping = CDOn(@"no-typing-animation");
  BOOL quotes = CDOn(@"loading-quotes");
  if (!theme && !noPending && !noTyping && !quotes) return;
  @try {
    if (theme) window.tintColor = CDSettings.shared.accentColor;
    NSArray<NSString *> *quoteLines =
        [[CDSettings.shared stringForKey:@"cordz.mod.loading-quotes.rules"]
            componentsSeparatedByString:@"\n"];
    CDWalkViews(window, 0, ^(UIView *view) {
      if (noPending && [view isKindOfClass:UITabBar.class]) {
        for (UITabBarItem *item in ((UITabBar *)view).items)
          if (item.badgeValue) {
            item.badgeValue = nil;
            [CDSettings.shared bumpCounter:@"no-pending-count.fired"];
          }
      }
      if ([view isKindOfClass:UILabel.class]) {
        UILabel *label = (UILabel *)view;
        NSString *text = label.text ?: @"";
        if (noTyping && [text.lowercaseString containsString:@"is typing"]) {
          // Keep the words, drop the animated dots that follow them.
          label.text = [text stringByReplacingOccurrencesOfString:@"..."
                                                       withString:@""];
          [CDSettings.shared bumpCounter:@"no-typing-animation.fired"];
        }
        if (quotes && quoteLines.count &&
            ([text containsString:@"Did you know"] ||
             [text containsString:@"Loading"])) {
          NSString *quote = quoteLines[arc4random_uniform((uint32_t)quoteLines.count)];
          if (quote.length && ![text isEqualToString:quote]) {
            label.text = quote;
            [CDSettings.shared bumpCounter:@"loading-quotes.fired"];
          }
        }
      }
    });
  } @catch (NSException *e) {
    CDLog([NSString stringWithFormat:@"scan apply failed: %@", e.reason]);
  }
}

static void CDSettingsEntryScan(void) {
  // Best-effort Discord Settings entry: when a Settings-like surface with an
  // Account row is on screen, pin a Cordz pill over it. Shake always works.
  if (CDMenuOpen) return;
  UIWindow *window = CDKeyWindow();
  if (!window) return;
  __block BOOL looksLikeSettings = NO;
  __block BOOL alreadyInjected = NO;
  CDWalkViews(window, 0, ^(UIView *view) {
    if (view.tag == 0xC04D2) alreadyInjected = YES;
    if ([view isKindOfClass:UILabel.class]) {
      NSString *text = ((UILabel *)view).text ?: @"";
      if ([text isEqualToString:@"Settings"] ||
          [text isEqualToString:@"Account"] ||
          [text isEqualToString:@"My Account"])
        looksLikeSettings = YES;
    }
  });
  if (!looksLikeSettings || alreadyInjected) return;
  UIButton *pill = [UIButton buttonWithType:UIButtonTypeSystem];
  pill.tag = 0xC04D2;
  [pill setTitle:@"Cordz" forState:UIControlStateNormal];
  [pill setImage:[UIImage systemImageNamed:@"puzzlepiece.extension.fill"]
        forState:UIControlStateNormal];
  pill.tintColor = UIColor.whiteColor;
  pill.backgroundColor = CDSettings.shared.accentColor;
  pill.layer.cornerRadius = 20;
  pill.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightBold];
  pill.frame = CGRectMake(window.bounds.size.width - 116,
                          window.bounds.size.height - 150, 100, 40);
  pill.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin |
                          UIViewAutoresizingFlexibleTopMargin;
  [pill addTarget:[CDSettings class] action:@selector(cdOpenMenu)
      forControlEvents:UIControlEventTouchUpInside];
  [window addSubview:pill];
  [CDSettings.shared bumpCounter:@"settingsEntry.injected"];
  CDLog(@"settings entry pill injected");
}

static void CDPictureInPictureScan(void) {
  if (!CDOn(@"picture-in-picture")) return;
  UIWindow *window = CDKeyWindow();
  if (!window) return;
  CDWalkViews(window, 0, ^(UIView *view) {
    if ([view.layer isKindOfClass:AVPlayerLayer.class]) {
      AVPlayerLayer *layer = (AVPlayerLayer *)view.layer;
      if (layer.player && AVPictureInPictureController.isPictureInPictureSupported) {
        static AVPictureInPictureController *controller;
        if (!controller || controller.playerLayer != layer) {
          controller = [[AVPictureInPictureController alloc]
              initWithPlayerLayer:layer];
          controller.canStartPictureInPictureAutomaticallyFromInline = YES;
          [CDSettings.shared bumpCounter:@"picture-in-picture.fired"];
        }
      }
    }
  });
}

// --------------------------------------------------------- character counter

static void CDUpdateCounter(UITextView *textView) {
  if (!CDOn(@"character-counter")) {
    CDCounterLabel.hidden = YES;
    return;
  }
  UIWindow *window = CDKeyWindow();
  if (!window) return;
  if (!CDCounterLabel) {
    CDCounterLabel = [UILabel new];
    CDCounterLabel.font = [UIFont monospacedDigitSystemFontOfSize:12
                                                           weight:UIFontWeightSemibold];
    CDCounterLabel.textColor = CDSettings.shared.accentColor;
    CDCounterLabel.backgroundColor = [UIColor colorWithWhite:0.08 alpha:0.85];
    CDCounterLabel.textAlignment = NSTextAlignmentCenter;
    CDCounterLabel.layer.cornerRadius = 10;
    CDCounterLabel.clipsToBounds = YES;
  }
  if (CDCounterLabel.superview != window) [window addSubview:CDCounterLabel];
  NSUInteger length = textView.text.length;
  CDCounterLabel.text = [NSString stringWithFormat:@"%lu / 2000",
                           (unsigned long)length];
  CDCounterLabel.textColor = length > 2000 ? UIColor.systemRedColor
                                            : CDSettings.shared.accentColor;
  CDCounterLabel.frame = CGRectMake(window.bounds.size.width - 104,
                                    window.bounds.size.height - 330, 92, 24);
  CDCounterLabel.hidden = NO;
  [window bringSubviewToFront:CDCounterLabel];
}

// -------------------------------------------------------------------- install

void CDFeaturesInstall(void) {
  if (CDInstalled) return;
  CDInstalled = YES;
  CDStage = 1;
  CDHookState = [NSMutableDictionary dictionary];
  @try {
    BOOL net = CDSwizzle(NSURLSession.class,
                         @selector(dataTaskWithRequest:completionHandler:),
                         @selector(cd_dataTaskWithRequest:completionHandler:));
    CDHookState[@"network"] = @(net);
    BOOL shake = CDSwizzle(UIWindow.class, @selector(motionEnded:withEvent:),
                           @selector(cd_motionEnded:withEvent:));
    CDHookState[@"shake"] = @(shake);
    CDSwizzle(NSURLSession.class,
              @selector(dataTaskWithURL:completionHandler:),
              @selector(cd_dataTaskWithURL:completionHandler:));
    CDSwizzle(NSURLSession.class,
              @selector(uploadTaskWithRequest:fromData:completionHandler:),
              @selector(cd_uploadTaskWithRequest:fromData:completionHandler:));
    CDSwizzle(NSURLSession.class, @selector(webSocketTaskWithURL:),
              @selector(cd_webSocketTaskWithURL:));
    CDSwizzle(NSURLSession.class, @selector(webSocketTaskWithRequest:),
              @selector(cd_webSocketTaskWithRequest:));
    CDSwizzle(NSURLSessionWebSocketTask.class,
              @selector(sendMessage:completionHandler:),
              @selector(cd_sendMessage:completionHandler:));
    CDSwizzle(NSURLSessionWebSocketTask.class,
              @selector(receiveMessageWithCompletionHandler:),
              @selector(cd_receiveMessageWithCompletionHandler:));
    BOOL audio = CDSwizzle(AVAudioPlayer.class, @selector(play),
                           @selector(cd_play));
    CDHookState[@"audio"] = @(audio);
    CDModsInstall();
    CDLog([NSString stringWithFormat:@"hooks network=%d shake=%d safe=%d",
           net, shake, CDSafeMode]);
  } @catch (NSException *e) {
    CDLog([NSString stringWithFormat:@"hook install failed: %@", e.reason]);
  }
  [[NSNotificationCenter defaultCenter]
      addObserverForName:UITextViewTextDidChangeNotification object:nil
                   queue:NSOperationQueue.mainQueue
              usingBlock:^(NSNotification *note) {
    if ([note.object isKindOfClass:UITextView.class])
      CDUpdateCounter(note.object);
  }];
  [[NSNotificationCenter defaultCenter]
      addObserverForName:UIKeyboardWillHideNotification object:nil
                   queue:NSOperationQueue.mainQueue
              usingBlock:^(__unused NSNotification *note) {
    CDCounterLabel.hidden = YES;
  }];
  // Periodic defensive scans; cheap when the scan mods are off.
  [NSTimer scheduledTimerWithTimeInterval:2.5 repeats:YES
                                    block:^(__unused NSTimer *timer) {
    CDStage = 2;
    CDScanApply();
    CDSettingsEntryScan();
    CDPictureInPictureScan();
    if (!CDMenuOpen) CDModsApply();
  }];
}

void CDFeaturesApply(void) {
  CDScanApply();
}

NSString *CDFeaturesDiagnostics(void) {
  NSMutableString *out = [NSMutableString string];
  [out appendFormat:@"Cordz %@\n", CDVersion];
  [out appendFormat:@"Stage: %ld  Safe mode: %@\n", (long)CDStage,
       CDSafeMode ? @"ON (hooks paused)" : @"off"];
  [out appendFormat:@"Hooks: network=%@ shake=%@\n",
       CDHookState[@"network"] ?: @"?", CDHookState[@"shake"] ?: @"?"];
  [out appendFormat:@"Tier 1 mods: %lu/%lu implemented, %lu coming\n",
       (unsigned long)[CDData implementedCountForTier:1],
       (unsigned long)[CDData tierOneMods].count,
       (unsigned long)([CDData tierOneMods].count -
                       [CDData implementedCountForTier:1])];
  [out appendFormat:@"Tier 2 mods: %lu/%lu implemented, %lu coming\n",
       (unsigned long)[CDData implementedCountForTier:2],
       (unsigned long)[CDData tierTwoMods].count,
       (unsigned long)([CDData tierTwoMods].count -
                       [CDData implementedCountForTier:2])];
  [out appendString:CDModsDiagnostics()];
  NSDictionary *counters = [CDSettings.shared counters];
  if (counters.count) {
    [out appendString:@"Counters:\n"];
    for (NSString *key in [counters.allKeys sortedArrayUsingSelector:@selector(compare:)])
      [out appendFormat:@"  %@ = %@\n", key, counters[key]];
  } else {
    [out appendString:@"Counters: none yet (enable a mod and use Discord)\n"];
  }
  if (CDLogLines.count) {
    [out appendString:@"Recent log:\n"];
    for (NSString *line in CDLogLines)
      [out appendFormat:@"  %@\n", line];
  }
  return out;
}
