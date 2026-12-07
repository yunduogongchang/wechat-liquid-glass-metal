// WGImporter.h — 从“文件”App / 分享菜单导入 .wxtheme / .json 盒子
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface WGImporter : NSObject <UIDocumentPickerDelegate>
- (void)presentImportPickerFromViewController:(UIViewController *)vc
                                   completion:(void (^)(BOOL success, NSError * _Nullable error))completion;
@end

NS_ASSUME_NONNULL_END
