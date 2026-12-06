#import "ObjCTry.h"

NSException * _Nullable MatineeTry(NS_NOESCAPE void (^block)(void)) {
    @try {
        block();
        return nil;
    } @catch (NSException *exception) {
        NSLog(@"Matinee: caught %@: %@", exception.name, exception.reason);
        return exception;
    }
}
