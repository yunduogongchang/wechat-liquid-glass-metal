// WGImporter.m
#import "WGImporter.h"
#import "WGThemeManager.h"
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

@implementation WGImporter {
    void (^_completion)(BOOL, NSError *);
}

- (void)presentImportPickerFromViewController:(UIViewController *)vc
                                   completion:(void (^)(BOOL, NSError *))completion {
    _completion = completion;
    NSArray<UTType *> *types;
    if (@available(iOS 14.0, *)) {
        UTType *wxtheme = [UTType typeWithFilenameExtension:@"wxtheme"];
        types = @[ wxtheme ?: UTTypeJSON, UTTypeJSON, UTTypePlainText ];
    } else {
        types = @[ UTTypeJSON ];
    }
    UIDocumentPickerViewController *picker =
        [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:types asCopy:YES];
    picker.delegate = self;
    picker.allowsMultipleSelection = NO;
    [vc presentViewController:picker animated:YES completion:nil];
}

#pragma mark - UIDocumentPickerDelegate

- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *url = urls.firstObject;
    if (!url) { if (_completion) _completion(NO, nil); return; }
    NSError *err = nil;
    BOOL ok = [[WGThemeManager shared] installThemeAtURL:url error:&err];
    if (_completion) _completion(ok, err);
}

- (void)documentPickerWasCancelled:(UIDocumentPickerViewController *)controller {
    if (_completion) _completion(NO, nil);
}
@end
