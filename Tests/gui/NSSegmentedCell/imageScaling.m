/* A segment's image scaling, as on macOS: NSImageScaleNone at first, set
   per segment on the cell or the control, kept in a keyed archive, and
   ignored for a segment that doesn't exist.  Checked against AppKit. */
#import "Testing.h"
#import <Foundation/NSKeyedArchiver.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSSegmentedCell.h>
#import <AppKit/NSSegmentedControl.h>

int main(int argc, const char **argv)
{
  START_SET("NSSegmentedCell imageScaling")

  NS_DURING
    [NSApplication sharedApplication];
  NS_HANDLER
    if ([[localException name] isEqualToString: NSInternalInconsistencyException])
      SKIP("It looks like GNUstep backend is not yet installed")
  NS_ENDHANDLER

  NSSegmentedCell *cell = AUTORELEASE([[NSSegmentedCell alloc] init]);
  NSSegmentedControl *control = AUTORELEASE([[NSSegmentedControl alloc]
    initWithFrame: NSMakeRect(0, 0, 100, 24)]);
  NSSegmentedCell *copy;
  NSData *data;

  [cell setSegmentCount: 3];
  PASS([cell imageScalingForSegment: 0] == NSImageScaleNone,
    "a segment's image isn't scaled at first");

  [cell setImageScaling: NSImageScaleNone forSegment: 1];
  [cell setImageScaling: NSImageScaleAxesIndependently forSegment: 2];
  PASS([cell imageScalingForSegment: 1] == NSImageScaleNone
    && [cell imageScalingForSegment: 2] == NSImageScaleAxesIndependently,
    "each segment keeps its scaling");

  [control setSegmentCount: 1];
  [control setImageScaling: NSImageScaleProportionallyUpOrDown forSegment: 0];
  PASS([control imageScalingForSegment: 0] == NSImageScaleProportionallyUpOrDown
    && [[control cell] imageScalingForSegment: 0]
      == NSImageScaleProportionallyUpOrDown,
    "the control sets it on its cell");

  data = [NSKeyedArchiver archivedDataWithRootObject: cell];
  copy = [NSKeyedUnarchiver unarchiveObjectWithData: data];
  PASS([copy imageScalingForSegment: 0] == NSImageScaleNone
    && [copy imageScalingForSegment: 2] == NSImageScaleAxesIndependently,
    "a keyed archive keeps it");

  [cell setImageScaling: NSImageScaleAxesIndependently forSegment: 7];
  PASS([cell imageScalingForSegment: 7] == NSImageScaleNone,
    "a segment that doesn't exist is ignored");

  END_SET("NSSegmentedCell imageScaling")
  return 0;
}
