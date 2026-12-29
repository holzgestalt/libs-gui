/* A view that Interface Builder shows at a fixed frame and lays out with
   constraints, but that has none, is pinned to its frame, as Interface
   Builder does when it compiles the XIB. TextMate's Terminal preferences
   are made of such views, among them a long wrapping label.
*/
#import "Testing.h"
#import <AppKit/AppKit.h>
#import <Additions/GNUstepGUI/GSXibKeyedUnarchiver.h>

static NSLayoutConstraint *
constraintFor(NSArray *constraints, id item, NSLayoutAttribute attribute)
{
  NSEnumerator *e = [constraints objectEnumerator];
  NSLayoutConstraint *c;

  while ((c = [e nextObject]) != nil)
    if ([c firstItem] == item && [c firstAttribute] == attribute)
      return c;
  return nil;
}

int main(void)
{
  START_SET("GSXib5KeyedUnarchiver fixed frames")
  [NSApplication sharedApplication];
  NSString *xml = @"<document type=\"com.apple.InterfaceBuilder3.Cocoa.XIB\" version=\"3.0\" targetRuntime=\"MacOSX.Cocoa\"><objects>"
    "<customView id=\"root\"><rect key=\"frame\" x=\"0\" y=\"0\" width=\"300\" height=\"200\"/>"
    "<subviews>"
    "<textField fixedFrame=\"YES\" translatesAutoresizingMaskIntoConstraints=\"NO\" id=\"label\">"
    "<rect key=\"frame\" x=\"18\" y=\"20\" width=\"260\" height=\"84\"/>"
    "<textFieldCell key=\"cell\" id=\"cell\" title=\"A long text that wraps within the frame Interface Builder gave it, over several lines.\"/>"
    "</textField>"
    "<customView fixedFrame=\"YES\" translatesAutoresizingMaskIntoConstraints=\"NO\" id=\"pinned\">"
    "<rect key=\"frame\" x=\"10\" y=\"150\" width=\"40\" height=\"30\"/></customView>"
    "<customView fixedFrame=\"YES\" id=\"resizing\">"
    "<rect key=\"frame\" x=\"60\" y=\"150\" width=\"40\" height=\"30\"/></customView>"
    "<customView fixedFrame=\"YES\" translatesAutoresizingMaskIntoConstraints=\"NO\" id=\"constrained\">"
    "<rect key=\"frame\" x=\"110\" y=\"150\" width=\"40\" height=\"30\"/></customView>"
    "</subviews><constraints>"
    "<constraint firstItem=\"constrained\" firstAttribute=\"leading\" secondItem=\"root\" secondAttribute=\"leading\" constant=\"120\" id=\"left\"/>"
    "</constraints></customView></objects></document>";
  id decoder = [GSXibKeyedUnarchiver unarchiverForReadingWithData:
    [xml dataUsingEncoding: NSUTF8StringEncoding]];
  NSView *root = [[decoder decodeObjectForKey: @"IBDocument.RootObjects"] objectAtIndex: 0];
  NSArray *subviews = [root subviews];
  NSView *label = [subviews objectAtIndex: 0];
  NSView *pinned = [subviews objectAtIndex: 1];
  NSView *resizing = [subviews objectAtIndex: 2];
  NSView *constrained = [subviews objectAtIndex: 3];
  NSArray *constraints = [root constraints];

  PASS(constraintFor(constraints, pinned, NSLayoutAttributeLeft) != nil
    && [constraintFor(constraints, pinned, NSLayoutAttributeLeft) constant] == 10,
    "a fixed frame is pinned at its left edge");
  PASS([constraintFor(constraints, pinned, NSLayoutAttributeTop) constant] == 20,
    "a fixed frame is pinned at its distance from the top");
  PASS([constraintFor(constraints, pinned, NSLayoutAttributeWidth) constant] == 40
    && [constraintFor(constraints, pinned, NSLayoutAttributeHeight) constant] == 30,
    "a fixed frame keeps its size");
  PASS(constraintFor(constraints, resizing, NSLayoutAttributeLeft) == nil,
    "a view that translates its autoresizing mask gets no constraints");
  PASS(constraintFor(constraints, constrained, NSLayoutAttributeTop) == nil
    && [constraints count] == 9,
    "a view that a constraint mentions keeps only its own");

  NSWindow *window = [[NSWindow alloc] initWithContentRect: NSMakeRect(0,0,300,200)
    styleMask: NSWindowStyleMaskBorderless backing: NSBackingStoreBuffered defer: NO];
  [window setReleasedWhenClosed: NO];
  [window setContentView: root];
  [window layoutIfNeeded];
  PASS(NSEqualRects([label frame], NSMakeRect(18, 20, 260, 84)),
    "a wrapping label keeps the frame it was given");
  PASS(NSEqualRects([pinned frame], NSMakeRect(10, 150, 40, 30)),
    "a pinned view keeps its frame");
  [window close];
  [window release];
  END_SET("GSXib5KeyedUnarchiver fixed frames")
  return 0;
}
