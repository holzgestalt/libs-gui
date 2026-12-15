#import "Testing.h"
#import <Foundation/NSArray.h>
#import <AppKit/NSViewController.h>

@interface Container : NSViewController
{
@public
  NSUInteger insertions;
  NSUInteger removals;
  NSViewController *resizedChild;
}
@end

@implementation Container
- (void) insertChildViewController: (NSViewController *)child atIndex: (NSInteger)index
{
  [super insertChildViewController: child atIndex: index];
  insertions++;
}

- (void) removeChildViewControllerAtIndex: (NSInteger)index
{
  [super removeChildViewControllerAtIndex: index];
  removals++;
}

- (void) preferredContentSizeDidChangeForViewController: (NSViewController *)child
{
  resizedChild = child;
}
@end

int main(void)
{
  START_SET("NSViewController containment")

  Container *first = AUTORELEASE([[Container alloc] init]);
  NSViewController *second = [[NSViewController alloc] init];
  NSViewController *a = AUTORELEASE([[NSViewController alloc] init]);
  NSViewController *b = AUTORELEASE([[NSViewController alloc] init]);
  NSMutableArray *children = [NSMutableArray arrayWithObjects: a, b, nil];

  PASS(first.childViewControllers != nil && [first.childViewControllers count] == 0,
       "a new controller has an empty child list");
  first.childViewControllers = children;
  [children removeAllObjects];
  PASS([first.childViewControllers count] == 2 && first->insertions == 2
       && a.parentViewController == first && b.parentViewController == first,
       "assigning children copies the order and uses the insertion method");

  NSArray *snapshot = first.childViewControllers;
  first.childViewControllers = [NSArray arrayWithObjects: b, a, nil];
  PASS([first.childViewControllers firstObject] == b && [snapshot firstObject] == a
       && first->removals == 1 && first->insertions == 3,
       "reordering an assigned list uses the container mutation methods");
  [first addChildViewController: b];
  PASS([first.childViewControllers count] == 2, "adding an existing child keeps it unique");

  a.preferredContentSize = NSMakeSize(100, 50);
  PASS(first->resizedChild == a, "the parent receives preferred content size changes");
  PASS(![first isViewLoaded] && ![a isViewLoaded] && ![b isViewLoaded],
       "managing a custom container's children leaves view loading lazy");

  [second addChildViewController: a];
  PASS(a.parentViewController == second && [first.childViewControllers count] == 1,
       "adding a child to a different parent removes it from the previous parent");
  PASS_EXCEPTION(({ [a addChildViewController: second]; }), NSInvalidArgumentException,
       "containment rejects a cycle");
  [b removeFromParentViewController];
  PASS(b.parentViewController == nil && [first.childViewControllers count] == 0,
       "a child can remove itself from its parent");
  RELEASE(second);
  PASS(a.parentViewController == nil, "children do not retain their parent");

  END_SET("NSViewController containment")
  return 0;
}
