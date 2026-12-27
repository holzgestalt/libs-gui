/* The image binding of buttons, the animate binding of progress indicators
   and the documentEdited binding of windows. */
#include "Testing.h"
#import <AppKit/AppKit.h>

@interface Model : NSObject
{
@public
  NSImage *icon;
  BOOL busy;
  BOOL running;
}
@end

@implementation Model
@end

int main(int argc, const char **argv)
{
  CREATE_AUTORELEASE_POOL(arp);

  START_SET("macOS bindings")
  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  Model *model = AUTORELEASE([Model new]);
  NSImage *image = AUTORELEASE([[NSImage alloc] initWithSize: NSMakeSize(4, 4)]);
  NSButton *button = AUTORELEASE([[NSButton alloc]
    initWithFrame: NSMakeRect(0, 0, 20, 20)]);
  NSProgressIndicator *progress = AUTORELEASE([[NSProgressIndicator alloc]
    initWithFrame: NSMakeRect(0, 0, 20, 20)]);
  NSWindow *window = AUTORELEASE([[NSWindow alloc]
    initWithContentRect: NSMakeRect(0, 0, 100, 100)
              styleMask: NSWindowStyleMaskTitled
                backing: NSBackingStoreBuffered
                  defer: YES]);

  [window setReleasedWhenClosed: NO];
  PASS([[button exposedBindings] containsObject: NSImageBinding]
    && [[progress exposedBindings] containsObject: NSAnimateBinding]
    && [[window exposedBindings] containsObject: NSDocumentEditedBinding],
    "buttons, progress indicators and windows expose the bindings");

  [button bind: NSImageBinding toObject: model withKeyPath: @"icon"
       options: nil];
  [model setValue: image forKey: @"icon"];
  PASS([button image] == image, "a button shows the image it is bound to");

  [progress setIndeterminate: YES];
  [progress bind: NSAnimateBinding toObject: model withKeyPath: @"busy"
         options: nil];
  [model setValue: [NSNumber numberWithBool: YES] forKey: @"busy"];
  PASS([[progress valueForKey: @"animate"] boolValue],
    "a progress indicator animates while it is bound to YES");
  [model setValue: [NSNumber numberWithBool: NO] forKey: @"busy"];
  PASS(![[progress valueForKey: @"animate"] boolValue],
    "and stops when it is bound to NO");

  [window bind: NSDocumentEditedBinding toObject: model
   withKeyPath: @"running" options: nil];
  [model setValue: [NSNumber numberWithBool: YES] forKey: @"running"];
  PASS([window isDocumentEdited], "a window is edited while bound to YES");
  [window unbind: NSDocumentEditedBinding];
  [button unbind: NSImageBinding];
  [progress unbind: NSAnimateBinding];
  END_SET("macOS bindings")

  START_SET("macOS constants")
  PASS_EQUAL(NSPasteboardNameGeneral, NSGeneralPboard,
    "the general pasteboard has one name");
  PASS_EQUAL(NSPasteboardTypeURL, NSURLPboardType,
    "the URL type is the URL pasteboard type");
  PASS(NSControlSizeExtraLarge > NSControlSizeLarge,
    "there is an extra large control size");
  END_SET("macOS constants")

  DESTROY(arp);
  return 0;
}
