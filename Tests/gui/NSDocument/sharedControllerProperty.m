/* +sharedDocumentController and the document lookups return the kind of
   object they are on macOS, so NSDocumentController.sharedDocumentController
   takes property syntax and a subclass can be assigned without a cast.
   Checked against AppKit. */
#import "Testing.h"
#import <AppKit/NSApplication.h>
#import <AppKit/NSDocument.h>
#import <AppKit/NSDocumentController.h>

@interface MyDocumentController : NSDocumentController
@end
@implementation MyDocumentController
@end

int main(int argc, const char **argv)
{
  START_SET("NSDocumentController shared controller property")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NSDocumentController.sharedDocumentController.autosavingDelay = 16.0;
  PASS(NSDocumentController.sharedDocumentController.autosavingDelay == 16.0,
    "autosavingDelay is set and read with dot syntax");
  NSDocumentController.sharedDocumentController.autosavingDelay = 0.0;

  NSDocument *current
    = NSDocumentController.sharedDocumentController.currentDocument;
  PASS(current == nil, "there is no current document");

  /* Compiles without a cast, as on macOS; the shared controller is an
     NSDocumentController here. */
  MyDocumentController *mine = [MyDocumentController sharedDocumentController];
  PASS(mine != nil, "the shared controller can be assigned to a subclass");

  END_SET("NSDocumentController shared controller property")
  return 0;
}
