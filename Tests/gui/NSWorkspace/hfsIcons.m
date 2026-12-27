#import "Testing.h"
#import <AppKit/AppKit.h>
#import <Carbon/Carbon.h>

int main()
{
  START_SET("NSWorkspace icons of HFS type codes")
    NSWorkspace	*ws;
    NSImage	*folder;
    NSImage	*unknown;

    NS_DURING
      {
	[NSApplication sharedApplication];
      }
    NS_HANDLER
      {
	if ([[localException name] isEqualToString: NSInternalInconsistencyException])
	  SKIP("It looks like GNUstep backend is not yet installed")
      }
    NS_ENDHANDLER

    ws = [NSWorkspace sharedWorkspace];
    folder = [ws iconForFileType: NSFileTypeForHFSTypeCode(kGenericFolderIcon)];
    unknown = [ws iconForFileType: NSFileTypeForHFSTypeCode(kUnknownFSObjectIcon)];
    PASS(folder != nil, "the generic folder type code has an icon")
    PASS(unknown != nil && unknown == [ws unknownFiletypeImage],
      "the unknown file's type code has the unknown file's icon")
    PASS(folder != unknown, "which isn't the folder's")
    PASS([ws iconForFileType: NSFileTypeForHFSTypeCode(kGenericDocumentIcon)]
      == [ws unknownFiletypeImage], "a generic document has the unknown file's icon")
    PASS([ws iconForFileType: NSFileTypeForHFSTypeCode(kGenericApplicationIcon)] != nil,
      "the generic application type code has an icon")
  END_SET("NSWorkspace icons of HFS type codes")
  return 0;
}
