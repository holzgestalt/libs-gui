#import "Testing.h"
#import <Foundation/NSAutoreleasePool.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSGeometry.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSScrollView.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSView.h>
#import <AppKit/NSLayoutConstraint.h>

static NSView *
addSubview(NSView *content)
{
  NSView *v = AUTORELEASE([[NSView alloc] initWithFrame: NSMakeRect(0, 0, 0, 0)]);
  [v setTranslatesAutoresizingMaskIntoConstraints: NO];
  [content addSubview: v];
  return v;
}

static void
activateFormat(NSString *format, NSDictionary *views)
{
  [NSLayoutConstraint activateConstraints:
    [NSLayoutConstraint constraintsWithVisualFormat: format
                                            options: 0
                                            metrics: nil
                                              views: views]];
}

int
main(int argc, const char **argv)
{
  START_SET("NSLayoutConstraint visual format")

  id first = @"first value";
  id second = @"second value";
  id missing = nil;
  NSDictionary *bindings = NSDictionaryOfVariableBindings(first, second);
  PASS([bindings count] == 2 && [bindings objectForKey: @"first"] == first
    && [bindings objectForKey: @"second"] == second,
    "NSDictionaryOfVariableBindings binds each variable by name");
  PASS_EXCEPTION((void)NSDictionaryOfVariableBindings(first, missing, second),
    NSInternalInconsistencyException, "NSDictionaryOfVariableBindings rejects nil values");

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NS_DURING
    {
      NSWindow *w = AUTORELEASE([[NSWindow alloc]
        initWithContentRect: NSMakeRect(0, 0, 300, 200)
                  styleMask: NSWindowStyleMaskBorderless
                    backing: NSBackingStoreBuffered
                      defer: NO]);
      NSView *content = [w contentView];

      NSView *a = addSubview(content);
      activateFormat(@"H:|-20-[a(100)]", [NSDictionary dictionaryWithObject: a forKey: @"a"]);

      NSView *b = addSubview(content);
      activateFormat(@"H:|-20-[b]-30-|", [NSDictionary dictionaryWithObject: b forKey: @"b"]);

      NSView *c = addSubview(content);
      activateFormat(@"V:|-10-[c]-20-|", [NSDictionary dictionaryWithObject: c forKey: @"c"]);

      NSScrollView *scroll = AUTORELEASE([[NSScrollView alloc] initWithFrame: NSZeroRect]);
      NSView *_panelView = AUTORELEASE([[NSView alloc] initWithFrame: NSZeroRect]);
      [_panelView setTranslatesAutoresizingMaskIntoConstraints: NO];
      [scroll setDocumentView: _panelView];
      NSArray *panelConstraints = [NSLayoutConstraint
        constraintsWithVisualFormat: @"H:|[_panelView]"
                            options: 0
                            metrics: nil
                              views: NSDictionaryOfVariableBindings(_panelView)];
      NSLayoutConstraint *leading = [panelConstraints firstObject];
      PASS([panelConstraints count] == 1 && [leading firstItem] == _panelView
        && [leading secondItem] == [scroll contentView]
        && [leading firstAttribute] == NSLayoutAttributeLeading
        && [leading secondAttribute] == NSLayoutAttributeLeading
        && [leading constant] == 0.0,
        "H:|[_panelView] pins the document view's leading edge to the clip view");
      [scroll addConstraints: panelConstraints];

      /* Connections take predicate lists, with relations and priorities. */
      NSView *d = addSubview(content);
      NSView *e = addSubview(content);
      NSArray *spacing = [NSLayoutConstraint
        constraintsWithVisualFormat: @"H:|-(3@53)-[d]-(>=3@53)-[e]-(>=6,<=20)-|"
                            options: 0
                            metrics: nil
                              views: NSDictionaryOfVariableBindings(d, e)];
      PASS([spacing count] == 4, "each predicate of a connection is a constraint");
      if ([spacing count] == 4)
        {
          NSLayoutConstraint *leadingD = [spacing objectAtIndex: 0];
          NSLayoutConstraint *between = [spacing objectAtIndex: 1];
          NSLayoutConstraint *trailingMin = [spacing objectAtIndex: 2];
          NSLayoutConstraint *trailingMax = [spacing objectAtIndex: 3];

          PASS([leadingD firstItem] == d && [leadingD secondItem] == content
            && [leadingD relation] == NSLayoutRelationEqual
            && [leadingD constant] == 3.0 && [leadingD priority] == 53,
            "|-(3@53)-[d] spaces d from the superview with priority 53");
          PASS([between firstItem] == e && [between secondItem] == d
            && [between firstAttribute] == NSLayoutAttributeLeading
            && [between secondAttribute] == NSLayoutAttributeTrailing
            && [between relation] == NSLayoutRelationGreaterThanOrEqual
            && [between constant] == 3.0 && [between priority] == 53,
            "[d]-(>=3@53)-[e] spaces e at least 3 from d");
          PASS([trailingMin relation] == NSLayoutRelationGreaterThanOrEqual
            && [trailingMin constant] == 6.0
            && [trailingMax relation] == NSLayoutRelationLessThanOrEqual
            && [trailingMax constant] == 20.0
            && [trailingMax priority] == NSLayoutPriorityRequired,
            "[e]-(>=6,<=20)-| bounds the space to the superview both ways");
        }
      PASS_EXCEPTION([NSLayoutConstraint
        constraintsWithVisualFormat: @"H:[d]-(>=3[e]"
                            options: 0
                            metrics: nil
                              views: NSDictionaryOfVariableBindings(d, e)],
        NSInvalidArgumentException, "an unclosed predicate list is refused");

      [w layoutIfNeeded];

      NSRect fa = [a frame];
      PASS(fabs(fa.origin.x - 20.0) < 0.01 && fabs(fa.size.width - 100.0) < 0.01,
        "H:|-20-[a(100)] places a at x=20 with width 100");

      NSRect fb = [b frame];
      PASS(fabs(fb.origin.x - 20.0) < 0.01 && fabs(fb.size.width - 250.0) < 0.01,
        "H:|-20-[b]-30-| insets b by 20 and 30 (width 250)");

      NSRect fc = [c frame];
      PASS(fabs(fc.origin.y - 20.0) < 0.01 && fabs(fc.size.height - 170.0) < 0.01,
        "V:|-10-[c]-20-| insets c by 10 top and 20 bottom (height 170)");
    }
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException]
      || [[localException name] isEqualToString: @"NSWindowServerCommunicationException"])
      SKIP("No display available")
  NS_ENDHANDLER

  END_SET("NSLayoutConstraint visual format")
  return 0;
}
