#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

// Tier 1 catalog. Each entry: id, name, description, author, version, icon
// (SF Symbol), status (implemented|coming), optional gear (settings hint).
// A mod is "implemented" only when CDFeatures has a defensive apply path for
// it; everything else is honestly marked coming in the menu. Never ship a
// dead toggle pretending to work.
@interface CDData : NSObject
+ (NSArray<NSDictionary *> *)tierOneMods;
+ (NSArray<NSDictionary *> *)tierTwoMods;
+ (NSArray<NSDictionary *> *)allMods;
+ (NSUInteger)implementedCountForTier:(NSInteger)tier;
+ (nullable NSDictionary *)modWithID:(NSString *)modID;
+ (NSUInteger)implementedCount;
@end

NS_ASSUME_NONNULL_END
