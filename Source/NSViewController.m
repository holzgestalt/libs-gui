/*
 NSViewController.m

 Copyright (C) 2010 Free Software Foundation, Inc.

 Author:  David Wetzel <dave@turbocat.de>
 Date: 2010

 This file is part of the GNUstep GUI Library.

 This library is free software; you can redistribute it and/or
 modify it under the terms of the GNU Lesser General Public
 License as published by the Free Software Foundation; either
 version 2 of the License, or (at your option) any later version.

 This library is distributed in the hope that it will be useful,
 but WITHOUT ANY WARRANTY; without even the implied warranty of
 MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.	 See the GNU
 Lesser General Public License for more details.

 You should have received a copy of the GNU Lesser General Public
 License along with this library; see the file COPYING.LIB.
 If not, see <http://www.gnu.org/licenses/> or write to the
 Free Software Foundation, 51 Franklin Street, Fifth Floor,
 Boston, MA 02110-1301, USA.
 */

#import <objc/runtime.h>

#import <Foundation/NSArray.h>
#import <Foundation/NSBundle.h>
#import <Foundation/NSException.h>
#import <Foundation/NSKeyedArchiver.h>
#import <Foundation/NSString.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSPointerArray.h>
#import <Foundation/NSValue.h>

#import "AppKit/NSKeyValueBinding.h"
#import "AppKit/NSNib.h"
#import "AppKit/NSView.h"
#import "AppKit/NSViewController.h"
#import "AppKit/NSStoryboardSegue.h"
#import "AppKit/NSStoryboard.h"
#import "AppKit/NSWindow.h"
#import "AppKit/NSWindowController.h"

@interface NSWindow (GSPreferredContentSize)
- (void) _preferredContentSizeDidChangeForViewController: (NSViewController *)controller;
@end

@implementation NSViewController

/* Weak association from a view back to its controller, so the view can drive
   the controller's appearance transitions as it moves between windows.  A
   responder-chain link cannot be used for this because -[NSView addSubview:]
   resets a view's next responder to its superview. */
static void *viewControllerAssociationKey = &viewControllerAssociationKey;

+ (NSViewController *) _viewControllerForView: (NSView *)aView
{
  return (NSViewController *)objc_getAssociatedObject(aView,
    viewControllerAssociationKey);
}

- (id)initWithNibName:(NSString *)nibNameOrNil
	       bundle:(NSBundle *)nibBundleOrNil
{
  self = [super init];
  if (self == nil)
    return nil;

  ASSIGN(_nibName, nibNameOrNil);
  ASSIGN(_nibBundle, nibBundleOrNil);

  return self;
}

- (instancetype) init
{
  return [self initWithNibName: nil bundle: nil];
}

- (void) dealloc
{
  for (NSViewController *child in _childViewControllers)
    child->_parentViewController = nil;
  DESTROY(_childViewControllers);

  // View Controllers are expect to release their own top-level objects
  [_topLevelObjects makeObjectsPerformSelector: @selector(release)];
  DESTROY(_nibName);
  DESTROY(_nibBundle);
  DESTROY(_representedObject);
  DESTROY(_title);
  DESTROY(_identifier);
  DESTROY(_topLevelObjects);
  DESTROY(_editors);
  DESTROY(_autounbinder);
  DESTROY(_designNibBundleIdentifier);
  DESTROY(_reserved);
  [self setView: nil];
  DESTROY(_segueMap);

  [super dealloc];
}

- (void)viewWillLoad
{
}

- (void)viewDidLoad
{
}

- (void) viewWillAppear: (BOOL)animated
{
  [self viewWillAppear];
}

- (void) viewIsAppearing: (BOOL)animated
{
}

- (void) viewDidAppear: (BOOL)animated
{
  [self viewDidAppear];
}

- (void) viewWillDisappear: (BOOL)animated
{
  [self viewWillDisappear];
}

- (void) viewDidDisappear: (BOOL)animated
{
  [self viewDidDisappear];
}

- (void) viewWillAppear
{
}

- (void) viewWillDisappear
{
}

- (void) viewDidAppear
{
}

- (void) viewDidDisappear
{
}

- (NSSize) preferredContentSize
{
  return _reserved == nil ? NSZeroSize : [_reserved sizeValue];
}

- (void) setPreferredContentSize: (NSSize)size
{
  NSSize oldSize = _reserved == nil ? NSZeroSize : [_reserved sizeValue];
  NSWindow *window;

  if (NSEqualSizes(oldSize, size))
    return;

  ASSIGN(_reserved, [NSValue valueWithSize: size]);
  [[self parentViewController] preferredContentSizeDidChangeForViewController: self];
  window = [view window];
  if ([window respondsToSelector:
        @selector(_preferredContentSizeDidChangeForViewController:)])
    [window _preferredContentSizeDidChangeForViewController: self];
}

- (void) updateViewConstraints
{
  [[self view] updateConstraints];
}

- (void) viewWillLayout
{
}

- (void) viewDidLayout
{
}

- (void)setRepresentedObject:(id)representedObject
{
  ASSIGN(_representedObject, representedObject);
}

- (id)representedObject
{
  return _representedObject;
}

- (void)setTitle:(NSString *)title
{
  // As in AppKit, setting the title does not load the view, as a subclass
  // may set it in -init, before what its view binds to is ready; a window
  // follows its content view controller's title itself.
  ASSIGN(_title, title);
}

- (NSString *)title
{
  return _title;
}

- (void) setIdentifier: (NSUserInterfaceItemIdentifier)identifier
{
  ASSIGNCOPY(_identifier, identifier);
}

- (NSUserInterfaceItemIdentifier) identifier
{
  return _identifier;
}

- (void) _loadViewAndNotify
{
  if (view == nil && !_vcFlags.nib_is_loaded)
    {
      [self loadView];
    }

  /* Send -viewDidLoad once the view exists, whether it was loaded from a nib,
     created in a -loadView override, or set directly. */
  if (view != nil && !_vcFlags.view_did_load)
    {
      _vcFlags.view_did_load = YES;
      [self viewDidLoad];
    }
}

- (NSView *)view
{
  [self _loadViewAndNotify];
  return view;
}

- (void)loadViewIfNeeded
{
  if (view == nil)
    {
      [self _loadViewAndNotify];
    }
}

- (BOOL)isViewLoaded
{
  return view != nil;
}

- (void)setView:(NSView *)aView
{
  if (view != aView)
    {
      if (view != nil)
	{
	  objc_setAssociatedObject(view, viewControllerAssociationKey,
	    nil, OBJC_ASSOCIATION_ASSIGN);
	}
      ASSIGN(view, aView);
      if (aView != nil)
	{
	  objc_setAssociatedObject(aView, viewControllerAssociationKey,
	    self, OBJC_ASSOCIATION_ASSIGN);
	}
    }
}

/* As in AppKit, a view appears when it is in a visible window: when it
   moves into one, or when its window is ordered in.  It disappears when it
   leaves a visible window, or when its window is ordered out. */

/* Sent by -[NSView _viewWillMoveToWindow:] on the controller's own view, while
   the view still reports its current window.  Predict the appearance change so
   the -viewWillAppear:/-viewWillDisappear: notifications precede the move. */
- (void) _viewWillMoveToWindow: (NSWindow *)newWindow
{
  [self _windowWillChangeVisibility: newWindow != nil && [newWindow isVisible]];
}

/* Sent by -[NSView _viewDidMoveToWindow] once the move has happened.  This is
   where the visible state actually flips, so it drives the -viewDidAppear: and
   -viewDidDisappear: notifications and guards against sending them twice. */
- (void) _viewDidMoveToWindow
{
  [self _windowDidChangeVisibility: [[view window] isVisible]];
}

/* Sent by the view's window before it is ordered in or out. */
- (void) _windowWillChangeVisibility: (BOOL)visible
{
  if (visible && !_vcFlags.view_is_visible)
    {
      [self viewWillAppear: NO];
    }
  else if (!visible && _vcFlags.view_is_visible)
    {
      [self viewWillDisappear: NO];
    }
}

/* Sent by the view's window once it is ordered in or out. */
- (void) _windowDidChangeVisibility: (BOOL)visible
{
  if (visible && !_vcFlags.view_is_visible)
    {
      _vcFlags.view_is_visible = YES;
      [self viewDidAppear: NO];
    }
  else if (!visible && _vcFlags.view_is_visible)
    {
      _vcFlags.view_is_visible = NO;
      [self viewDidDisappear: NO];
    }
}

- (void)loadView
{
  NSNib *nib;
  NSString *name = [self nibName];

  if (_vcFlags.nib_is_loaded)
    {
      return;
    }

  if (name == nil)
    {
      NSBundle *bundle = [self nibBundle];

      /* Without a name, use the nib named after the class, if there is one.
         The name of a Swift class starts with its module. */
      name = [[NSStringFromClass([self class])
        componentsSeparatedByString: @"."] lastObject];
      if (bundle == nil)
        {
          bundle = [NSBundle mainBundle];
        }
      if ([bundle pathForNibResource: name] == nil)
        {
          return;
        }
    }

  [self viewWillLoad];
  nib = [[NSNib alloc] initWithNibNamed: name
				 bundle: [self nibBundle]];
  if ((nib != nil) && [nib instantiateNibWithOwner: self
				    topLevelObjects: &_topLevelObjects])
    {
      RETAIN(_topLevelObjects);
      _vcFlags.nib_is_loaded = YES;
      // FIXME: Need to resolve possible retain cycles here
      _vcFlags.view_did_load = YES;
      [self viewDidLoad];
    }
  else
    {
      NSLog(@"%@: could not load nib named %@.nib", [self class], name);
    }
  RELEASE(nib);
}

- (NSString *)nibName
{
  return _nibName;
}

- (NSBundle *)nibBundle
{
  return _nibBundle;
}

// Dismiss
- (void) dismissViewController: (NSViewController *)viewController
{
  [viewController viewDidDisappear: NO];
}

- (void) dismissController: (id)sender
{
  [self dismissViewController: self];
}

// NSSeguePerforming methods...
- (void) performSegueWithIdentifier: (NSStoryboardSegueIdentifier)identifier
			     sender: (id)sender
{
  NSStoryboardSegue *segue = [_segueMap objectForKey: identifier];
  [self prepareForSegue: segue
		 sender: sender];
  [segue perform];
}

- (void) prepareForSegue: (NSStoryboardSegue *)segue
		  sender: (id)sender
{
  // do nothing in base class method...
}

- (BOOL) shouldPerformSegueWithIdentifier: (NSStoryboardSegueIdentifier)identifier
				   sender: (id)sender
{
  return YES;
}

- (NSString *) description
{
  return [NSString stringWithFormat: @"%@ - view = %@", [super description], view];
}

// NSCoding
- (id) initWithCoder: (NSCoder *)aDecoder
{
  self = [super initWithCoder: aDecoder];
  if (!self)
    {
      return nil;
    }

  _segueMap = RETAIN([NSMapTable strongToWeakObjectsMapTable]);
  if ([aDecoder allowsKeyedCoding])
    {
      NSView *aView = [aDecoder decodeObjectForKey: @"NSView"];
      [self setView: aView];
      if ([aDecoder containsValueForKey: @"NSUserInterfaceItemIdentifier"])
        {
          [self setIdentifier:
            [aDecoder decodeObjectForKey: @"NSUserInterfaceItemIdentifier"]];
        }
    }
  else
    {
      NSView *aView;

      [aDecoder decodeValueOfObjCType: @encode(id) at: &aView];
      [self setView: aView];
    }
  return self;
}

- (void) encodeWithCoder: (NSCoder *)aCoder
{
  [super encodeWithCoder: aCoder];

  if ([aCoder allowsKeyedCoding])
    {
      [aCoder encodeObject: [self view] forKey: @"NSView"];
      if (_identifier != nil)
        {
          [aCoder encodeObject: _identifier
                        forKey: @"NSUserInterfaceItemIdentifier"];
        }
    }
  else
    {
      [aCoder encodeObject: [self view]];
    }
}

@end

@implementation NSViewController (NSViewControllerContainer)

- (NSViewController *) parentViewController
{
  return _parentViewController;
}

- (NSArray *) childViewControllers
{
  return _childViewControllers == nil ? [NSArray array]
    : AUTORELEASE([_childViewControllers copy]);
}

- (void) _validateChildViewController: (NSViewController *)child
{
  if (![child isKindOfClass: [NSViewController class]])
    [NSException raise: NSInvalidArgumentException
                format: @"Expected a child view controller"];

  for (NSViewController *ancestor = self; ancestor != nil;
       ancestor = ancestor->_parentViewController)
    if (ancestor == child)
      [NSException raise: NSInvalidArgumentException
                  format: @"A view controller cannot contain itself or an ancestor"];
}

- (void) setChildViewControllers: (NSArray *)controllers
{
  NSMutableArray *children = [NSMutableArray arrayWithCapacity: [controllers count]];

  for (NSViewController *child in controllers)
    {
      [self _validateChildViewController: child];
      if ([children indexOfObjectIdenticalTo: child] == NSNotFound)
        [children addObject: child];
    }

  for (NSUInteger i = [_childViewControllers count]; i > 0; i--)
    if ([children indexOfObjectIdenticalTo: [_childViewControllers objectAtIndex: i - 1]]
        == NSNotFound)
      [self removeChildViewControllerAtIndex: i - 1];

  for (NSUInteger i = 0; i < [children count]; i++)
    {
      NSViewController *child = [children objectAtIndex: i];
      NSUInteger oldIndex = _childViewControllers == nil ? NSNotFound
        : [_childViewControllers indexOfObjectIdenticalTo: child];

      if (oldIndex == i)
        continue;
      if (oldIndex != NSNotFound)
        [self removeChildViewControllerAtIndex: oldIndex];
      [self insertChildViewController: child atIndex: i];
    }
}

- (void) addChildViewController: (NSViewController *)child
{
  [self insertChildViewController: child atIndex: [_childViewControllers count]];
}

- (void) removeFromParentViewController
{
  NSViewController *parent = _parentViewController;

  if (parent != nil)
    [parent removeChildViewControllerAtIndex:
      [parent->_childViewControllers indexOfObjectIdenticalTo: self]];
}

- (void) insertChildViewController: (NSViewController *)child atIndex: (NSInteger)index
{
  [self _validateChildViewController: child];
  if (index < 0 || (NSUInteger)index > [_childViewControllers count])
    [NSException raise: NSRangeException
                format: @"Invalid child view controller index %ld", (long)index];
  if (child->_parentViewController == self)
    return;

  RETAIN(child);
  @try
    {
      if (child->_parentViewController != nil)
        [child removeFromParentViewController];
      if (child->_parentViewController != nil)
        [NSException raise: NSInternalInconsistencyException
                    format: @"The child view controller still has a parent"];
      if (_childViewControllers == nil)
        _childViewControllers = [[NSMutableArray alloc] init];
      [_childViewControllers insertObject: child atIndex: index];
      child->_parentViewController = self;
    }
  @finally
    {
      RELEASE(child);
    }
}

- (void) removeChildViewControllerAtIndex: (NSInteger)index
{
  if (index < 0 || (NSUInteger)index >= [_childViewControllers count])
    [NSException raise: NSRangeException
                format: @"Invalid child view controller index %ld", (long)index];

  NSViewController *child = [_childViewControllers objectAtIndex: index];
  child->_parentViewController = nil;
  [_childViewControllers removeObjectAtIndex: index];
}

- (void) preferredContentSizeDidChangeForViewController: (NSViewController *)viewController
{
}

@end

@implementation NSViewController (NSEditorRegistration)
- (void) objectDidBeginEditing: (id)editor
{
  if (editor == nil)
    {
      return;
    }
  if (_editors == nil)
    {
      _editors = RETAIN([NSPointerArray strongObjectsPointerArray]);
    }
  [_editors addPointer: editor];
}

- (void) objectDidEndEditing: (id)editor
{
  NSUInteger i = [_editors count];

  while (i-- > 0)
    {
      if ([_editors pointerAtIndex: i] == editor)
        {
          [_editors removePointerAtIndex: i];
          return;
        }
    }
}

@end

@implementation NSViewController (NSEditor)
- (void)commitEditingWithDelegate:(id)delegate
		didCommitSelector:(SEL)didCommitSelector
		      contextInfo:(void *)contextInfo
{
  BOOL res = [self commitEditing];

  if (delegate && didCommitSelector && [delegate respondsToSelector: didCommitSelector])
    {
      void (*didCommit)(id, SEL, id, BOOL, void*);

      didCommit = (void (*)(id, SEL, id, BOOL, void*))[delegate methodForSelector:
								 didCommitSelector];
      didCommit(delegate, didCommitSelector, self, res, contextInfo);
    }
}

/* As in AppKit, the view controller commits the editors that registered
   with it, and succeeds when they all do, as it does with none. */
- (BOOL)commitEditing
{
  NSArray *editors = [_editors allObjects];
  NSUInteger i;

  for (i = 0; i < [editors count]; i++)
    {
      id editor = [editors objectAtIndex: i];

      if ([editor respondsToSelector: @selector(commitEditing)]
          && ![editor commitEditing])
        {
          return NO;
        }
    }
  return YES;
}

- (void)discardEditing
{
  NSArray *editors = [_editors allObjects];
  NSUInteger i;

  for (i = 0; i < [editors count]; i++)
    {
      id editor = [editors objectAtIndex: i];

      if ([editor respondsToSelector: @selector(discardEditing)])
        {
          [editor discardEditing];
        }
    }
}
@end
