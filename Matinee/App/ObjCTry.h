#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Runs `block` and hands back any Objective-C exception it raised instead of letting it end the app.
/// Some system services (notifications, Live Activities) raise one when Matinee runs inside another app,
/// such as LiveContainer, where iOS doesn't know Matinee as an installed app. Swift can't catch those itself.
NSException * _Nullable MatineeTry(NS_NOESCAPE void (^block)(void));

NS_ASSUME_NONNULL_END
