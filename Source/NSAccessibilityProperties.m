/* Implementation of class NSAccessibilityCustomElement
   Copyright (C) 2020 Free Software Foundation, Inc.
   
   By: Gregory John Casamento
   Date: Mon 15 Jun 2020 03:19:09 AM EDT

   This file is part of the GNUstep Library.
   
   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2.1 of the License, or (at your option) any later version.
   
   This library is distributed in the hope that it will be useful,
   but WITHOUT ANY WARRANTY; without even the implied warranty of
   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
   Lesser General Public License for more details.
   
   You should have received a copy of the GNU Lesser General Public
   License along with this library; if not, write to the Free
   Software Foundation, Inc., 51 Franklin Street, Fifth Floor,
   Boston, MA 02110 USA.
*/

#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import "AppKit/NSAccessibility.h"
#import "AppKit/NSAccessibilityElement.h"
#import "AppKit/NSApplication.h"
#import "AppKit/NSButton.h"
#import "AppKit/NSCell.h"
#import "AppKit/NSControl.h"
#import "AppKit/NSMenu.h"
#import "AppKit/NSTextField.h"
#import "AppKit/NSView.h"
#import "AppKit/NSWindow.h"

NSString *const NSAccessibilityException = @"NSAccessibilityException";

/* What an object was told about itself for assistive applications, by the
   NSAccessibility protocol's setters: its attributes' values, by attribute
   name. */
static char storageKey;

static NSMutableDictionary *
storage(id object, BOOL create)
{
  NSMutableDictionary *d = objc_getAssociatedObject(object, &storageKey);

  if (d == nil && create)
    {
      d = [NSMutableDictionary new];
      objc_setAssociatedObject(object, &storageKey, d,
                               OBJC_ASSOCIATION_RETAIN_NONATOMIC);
      RELEASE(d);
    }
  return d;
}

static id
stored(id object, NSString *key)
{
  return [storage(object, NO) objectForKey: key];
}

static void
store(id object, NSString *key, id value)
{
  if (value == nil)
    {
      [storage(object, NO) removeObjectForKey: key];
    }
  else
    {
      [storage(object, YES) setObject: value forKey: key];
    }
}

#define GS_AX_OBJECT(type, get, set, key) \
- (type) get { return stored(self, key); } \
- (void) set: (type)value { store(self, key, value); }
#define GS_AX_BOOL(get, set, key) \
- (BOOL) get { return [stored(self, key) boolValue]; } \
- (void) set: (BOOL)value \
{ store(self, key, [NSNumber numberWithBool: value]); }
#define GS_AX_INTEGER(type, get, set, key) \
- (type) get { return (type)[stored(self, key) integerValue]; } \
- (void) set: (type)value \
{ store(self, key, [NSNumber numberWithInteger: value]); }
#define GS_AX_FLOAT(get, set, key) \
- (float) get { return [stored(self, key) floatValue]; } \
- (void) set: (float)value \
{ store(self, key, [NSNumber numberWithFloat: value]); }
#define GS_AX_RECT(get, set, key) \
- (NSRect) get \
{ id v = stored(self, key); return v ? [v rectValue] : NSZeroRect; } \
- (void) set: (NSRect)value { store(self, key, [NSValue valueWithRect: value]); }
#define GS_AX_POINT(get, set, key) \
- (NSPoint) get \
{ id v = stored(self, key); return v ? [v pointValue] : NSZeroPoint; } \
- (void) set: (NSPoint)value \
{ store(self, key, [NSValue valueWithPoint: value]); }
#define GS_AX_RANGE(get, set, key) \
- (NSRange) get \
{ id v = stored(self, key); return v ? [v rangeValue] : NSMakeRange(0, 0); } \
- (void) set: (NSRange)value \
{ store(self, key, [NSValue valueWithRange: value]); }

/* The attributes of the NSAccessibility protocol, for the attribute
   methods of the informal protocol. */
typedef struct
{
  SEL getter;
  SEL setter;
  char kind;
} GSAXAttribute;

static NSMapTable *attributes = nil;

static void
addAttribute(NSString *name, SEL getter, SEL setter, char kind)
{
  GSAXAttribute *a = malloc(sizeof(GSAXAttribute));

  a->getter = getter;
  a->setter = setter;
  a->kind = kind;
  NSMapInsert(attributes, name, a);
}

#define GS_AX_ENTRY(key, get, set, kind) \
  addAttribute(key, @selector(get), @selector(set), kind)

static GSAXAttribute *
attributeNamed(NSString *name)
{
  if (attributes == nil)
    {
      attributes = NSCreateMapTable(NSObjectMapKeyCallBacks,
        NSNonOwnedPointerMapValueCallBacks, 128);
  GS_AX_ENTRY(@"AXFrame", accessibilityFrame, setAccessibilityFrame:, 'R');
  GS_AX_ENTRY(NSAccessibilityFocusedAttribute, isAccessibilityFocused, setAccessibilityFocused:, 'B');
  GS_AX_ENTRY(NSAccessibilityActivationPointAttribute, accessibilityActivationPoint, setAccessibilityActivationPoint:, 'P');
  GS_AX_ENTRY(NSAccessibilityTopLevelUIElementAttribute, accessibilityTopLevelUIElement, setAccessibilityTopLevelUIElement:, 'O');
  GS_AX_ENTRY(NSAccessibilityURLAttribute, accessibilityURL, setAccessibilityURL:, 'O');
  GS_AX_ENTRY(NSAccessibilityValueAttribute, accessibilityValue, setAccessibilityValue:, 'O');
  GS_AX_ENTRY(NSAccessibilityValueDescriptionAttribute, accessibilityValueDescription, setAccessibilityValueDescription:, 'O');
  GS_AX_ENTRY(NSAccessibilityVisibleChildrenAttribute, accessibilityVisibleChildren, setAccessibilityVisibleChildren:, 'O');
  GS_AX_ENTRY(NSAccessibilitySubroleAttribute, accessibilitySubrole, setAccessibilitySubrole:, 'O');
  GS_AX_ENTRY(NSAccessibilityTitleAttribute, accessibilityTitle, setAccessibilityTitle:, 'O');
  GS_AX_ENTRY(NSAccessibilityTitleUIElementAttribute, accessibilityTitleUIElement, setAccessibilityTitleUIElement:, 'O');
  GS_AX_ENTRY(NSAccessibilityNextContentsAttribute, accessibilityNextContents, setAccessibilityNextContents:, 'O');
  GS_AX_ENTRY(NSAccessibilityOrientationAttribute, accessibilityOrientation, setAccessibilityOrientation:, 'I');
  GS_AX_ENTRY(NSAccessibilityOverflowButtonAttribute, accessibilityOverflowButton, setAccessibilityOverflowButton:, 'O');
  GS_AX_ENTRY(NSAccessibilityParentAttribute, accessibilityParent, setAccessibilityParent:, 'O');
  GS_AX_ENTRY(NSAccessibilityPlaceholderValueAttribute, accessibilityPlaceholderValue, setAccessibilityPlaceholderValue:, 'O');
  GS_AX_ENTRY(NSAccessibilityPreviousContentsAttribute, accessibilityPreviousContents, setAccessibilityPreviousContents:, 'O');
  GS_AX_ENTRY(NSAccessibilityRoleAttribute, accessibilityRole, setAccessibilityRole:, 'O');
  GS_AX_ENTRY(NSAccessibilityRoleDescriptionAttribute, accessibilityRoleDescription, setAccessibilityRoleDescription:, 'O');
  GS_AX_ENTRY(NSAccessibilitySearchButtonAttribute, accessibilitySearchButton, setAccessibilitySearchButton:, 'O');
  GS_AX_ENTRY(NSAccessibilitySearchMenuAttribute, accessibilitySearchMenu, setAccessibilitySearchMenu:, 'O');
  GS_AX_ENTRY(NSAccessibilitySelectedAttribute, isAccessibilitySelected, setAccessibilitySelected:, 'B');
  GS_AX_ENTRY(NSAccessibilitySelectedChildrenAttribute, accessibilitySelectedChildren, setAccessibilitySelectedChildren:, 'O');
  GS_AX_ENTRY(NSAccessibilityServesAsTitleForUIElementsAttribute, accessibilityServesAsTitleForUIElements, setAccessibilityServesAsTitleForUIElements:, 'O');
  GS_AX_ENTRY(NSAccessibilityShownMenuAttribute, accessibilityShownMenu, setAccessibilityShownMenu:, 'O');
  GS_AX_ENTRY(NSAccessibilityMinValueAttribute, accessibilityMinValue, setAccessibilityMinValue:, 'O');
  GS_AX_ENTRY(NSAccessibilityMaxValueAttribute, accessibilityMaxValue, setAccessibilityMaxValue:, 'O');
  GS_AX_ENTRY(NSAccessibilityLinkedUIElementsAttribute, accessibilityLinkedUIElements, setAccessibilityLinkedUIElements:, 'O');
  GS_AX_ENTRY(NSAccessibilityWindowAttribute, accessibilityWindow, setAccessibilityWindow:, 'O');
  GS_AX_ENTRY(NSAccessibilityIdentifierAttribute, accessibilityIdentifier, setAccessibilityIdentifier:, 'O');
  GS_AX_ENTRY(NSAccessibilityHelpAttribute, accessibilityHelp, setAccessibilityHelp:, 'O');
  GS_AX_ENTRY(NSAccessibilityFilenameAttribute, accessibilityFilename, setAccessibilityFilename:, 'O');
  GS_AX_ENTRY(NSAccessibilityExpandedAttribute, isAccessibilityExpanded, setAccessibilityExpanded:, 'B');
  GS_AX_ENTRY(NSAccessibilityEditedAttribute, isAccessibilityEdited, setAccessibilityEdited:, 'B');
  GS_AX_ENTRY(NSAccessibilityEnabledAttribute, isAccessibilityEnabled, setAccessibilityEnabled:, 'B');
  GS_AX_ENTRY(NSAccessibilityChildrenAttribute, accessibilityChildren, setAccessibilityChildren:, 'O');
  GS_AX_ENTRY(@"AXChildrenInNavigationOrder", accessibilityChildrenInNavigationOrder, setAccessibilityChildrenInNavigationOrder:, 'O');
  GS_AX_ENTRY(NSAccessibilityClearButtonAttribute, accessibilityClearButton, setAccessibilityClearButton:, 'O');
  GS_AX_ENTRY(NSAccessibilityCancelButtonAttribute, accessibilityCancelButton, setAccessibilityCancelButton:, 'O');
  GS_AX_ENTRY(@"AXProtectedContent", isAccessibilityProtectedContent, setAccessibilityProtectedContent:, 'B');
  GS_AX_ENTRY(NSAccessibilityContentsAttribute, accessibilityContents, setAccessibilityContents:, 'O');
  GS_AX_ENTRY(NSAccessibilityDescriptionAttribute, accessibilityLabel, setAccessibilityLabel:, 'O');
  GS_AX_ENTRY(NSAccessibilityAlternateUIVisibleAttribute, isAccessibilityAlternateUIVisible, setAccessibilityAlternateUIVisible:, 'B');
  GS_AX_ENTRY(NSAccessibilitySharedFocusElementsAttribute, accessibilitySharedFocusElements, setAccessibilitySharedFocusElements:, 'O');
  GS_AX_ENTRY(@"AXRequired", isAccessibilityRequired, setAccessibilityRequired:, 'B');
  GS_AX_ENTRY(@"AXCustomRotors", accessibilityCustomRotors, setAccessibilityCustomRotors:, 'O');
  GS_AX_ENTRY(@"AXCustomActions", accessibilityCustomActions, setAccessibilityCustomActions:, 'O');
  GS_AX_ENTRY(@"AXApplicationFocusedUIElement", accessibilityApplicationFocusedUIElement, setAccessibilityApplicationFocusedUIElement:, 'O');
  GS_AX_ENTRY(NSAccessibilityMainWindowAttribute, accessibilityMainWindow, setAccessibilityMainWindow:, 'O');
  GS_AX_ENTRY(NSAccessibilityHiddenAttribute, isAccessibilityHidden, setAccessibilityHidden:, 'B');
  GS_AX_ENTRY(NSAccessibilityFrontmostAttribute, isAccessibilityFrontmost, setAccessibilityFrontmost:, 'B');
  GS_AX_ENTRY(NSAccessibilityFocusedWindowAttribute, accessibilityFocusedWindow, setAccessibilityFocusedWindow:, 'O');
  GS_AX_ENTRY(NSAccessibilityWindowsAttribute, accessibilityWindows, setAccessibilityWindows:, 'O');
  GS_AX_ENTRY(NSAccessibilityExtrasMenuBarAttribute, accessibilityExtrasMenuBar, setAccessibilityExtrasMenuBar:, 'O');
  GS_AX_ENTRY(NSAccessibilityMenuBarAttribute, accessibilityMenuBar, setAccessibilityMenuBar:, 'O');
  GS_AX_ENTRY(NSAccessibilityColumnTitlesAttribute, accessibilityColumnTitles, setAccessibilityColumnTitles:, 'O');
  GS_AX_ENTRY(NSAccessibilityOrderedByRowAttribute, isAccessibilityOrderedByRow, setAccessibilityOrderedByRow:, 'B');
  GS_AX_ENTRY(NSAccessibilityHorizontalUnitsAttribute, accessibilityHorizontalUnits, setAccessibilityHorizontalUnits:, 'I');
  GS_AX_ENTRY(NSAccessibilityVerticalUnitsAttribute, accessibilityVerticalUnits, setAccessibilityVerticalUnits:, 'I');
  GS_AX_ENTRY(NSAccessibilityHorizontalUnitDescriptionAttribute, accessibilityHorizontalUnitDescription, setAccessibilityHorizontalUnitDescription:, 'O');
  GS_AX_ENTRY(NSAccessibilityVerticalUnitDescriptionAttribute, accessibilityVerticalUnitDescription, setAccessibilityVerticalUnitDescription:, 'O');
  GS_AX_ENTRY(NSAccessibilityHandlesAttribute, accessibilityHandles, setAccessibilityHandles:, 'O');
  GS_AX_ENTRY(NSAccessibilityWarningValueAttribute, accessibilityWarningValue, setAccessibilityWarningValue:, 'O');
  GS_AX_ENTRY(NSAccessibilityCriticalValueAttribute, accessibilityCriticalValue, setAccessibilityCriticalValue:, 'O');
  GS_AX_ENTRY(NSAccessibilityDisclosingAttribute, isAccessibilityDisclosed, setAccessibilityDisclosed:, 'B');
  GS_AX_ENTRY(NSAccessibilityDisclosedByRowAttribute, accessibilityDisclosedByRow, setAccessibilityDisclosedByRow:, 'O');
  GS_AX_ENTRY(NSAccessibilityDisclosedRowsAttribute, accessibilityDisclosedRows, setAccessibilityDisclosedRows:, 'O');
  GS_AX_ENTRY(NSAccessibilityDisclosureLevelAttribute, accessibilityDisclosureLevel, setAccessibilityDisclosureLevel:, 'I');
  GS_AX_ENTRY(NSAccessibilityMarkerUIElementsAttribute, accessibilityMarkerUIElements, setAccessibilityMarkerUIElements:, 'O');
  GS_AX_ENTRY(NSAccessibilityMarkerValuesAttribute, accessibilityMarkerValues, setAccessibilityMarkerValues:, 'O');
  GS_AX_ENTRY(NSAccessibilityMarkerGroupUIElementAttribute, accessibilityMarkerGroupUIElement, setAccessibilityMarkerGroupUIElement:, 'O');
  GS_AX_ENTRY(NSAccessibilityUnitsAttribute, accessibilityUnits, setAccessibilityUnits:, 'I');
  GS_AX_ENTRY(NSAccessibilityUnitDescriptionAttribute, accessibilityUnitDescription, setAccessibilityUnitDescription:, 'O');
  GS_AX_ENTRY(NSAccessibilityMarkerTypeAttribute, accessibilityRulerMarkerType, setAccessibilityRulerMarkerType:, 'I');
  GS_AX_ENTRY(NSAccessibilityMarkerTypeDescriptionAttribute, accessibilityMarkerTypeDescription, setAccessibilityMarkerTypeDescription:, 'O');
  GS_AX_ENTRY(NSAccessibilityHorizontalScrollBarAttribute, accessibilityHorizontalScrollBar, setAccessibilityHorizontalScrollBar:, 'O');
  GS_AX_ENTRY(NSAccessibilityVerticalScrollBarAttribute, accessibilityVerticalScrollBar, setAccessibilityVerticalScrollBar:, 'O');
  GS_AX_ENTRY(NSAccessibilityAllowedValuesAttribute, accessibilityAllowedValues, setAccessibilityAllowedValues:, 'O');
  GS_AX_ENTRY(NSAccessibilityLabelUIElementsAttribute, accessibilityLabelUIElements, setAccessibilityLabelUIElements:, 'O');
  GS_AX_ENTRY(NSAccessibilityLabelValueAttribute, accessibilityLabelValue, setAccessibilityLabelValue:, 'F');
  GS_AX_ENTRY(NSAccessibilitySplittersAttribute, accessibilitySplitters, setAccessibilitySplitters:, 'O');
  GS_AX_ENTRY(NSAccessibilityDecrementButtonAttribute, accessibilityDecrementButton, setAccessibilityDecrementButton:, 'O');
  GS_AX_ENTRY(NSAccessibilityIncrementButtonAttribute, accessibilityIncrementButton, setAccessibilityIncrementButton:, 'O');
  GS_AX_ENTRY(NSAccessibilityTabsAttribute, accessibilityTabs, setAccessibilityTabs:, 'O');
  GS_AX_ENTRY(NSAccessibilityHeaderAttribute, accessibilityHeader, setAccessibilityHeader:, 'O');
  GS_AX_ENTRY(NSAccessibilityColumnCountAttribute, accessibilityColumnCount, setAccessibilityColumnCount:, 'I');
  GS_AX_ENTRY(NSAccessibilityRowCountAttribute, accessibilityRowCount, setAccessibilityRowCount:, 'I');
  GS_AX_ENTRY(NSAccessibilityIndexAttribute, accessibilityIndex, setAccessibilityIndex:, 'I');
  GS_AX_ENTRY(NSAccessibilityColumnsAttribute, accessibilityColumns, setAccessibilityColumns:, 'O');
  GS_AX_ENTRY(NSAccessibilityRowsAttribute, accessibilityRows, setAccessibilityRows:, 'O');
  GS_AX_ENTRY(NSAccessibilityVisibleRowsAttribute, accessibilityVisibleRows, setAccessibilityVisibleRows:, 'O');
  GS_AX_ENTRY(NSAccessibilitySelectedRowsAttribute, accessibilitySelectedRows, setAccessibilitySelectedRows:, 'O');
  GS_AX_ENTRY(NSAccessibilityVisibleColumnsAttribute, accessibilityVisibleColumns, setAccessibilityVisibleColumns:, 'O');
  GS_AX_ENTRY(NSAccessibilitySelectedColumnsAttribute, accessibilitySelectedColumns, setAccessibilitySelectedColumns:, 'O');
  GS_AX_ENTRY(NSAccessibilitySortDirectionAttribute, accessibilitySortDirection, setAccessibilitySortDirection:, 'I');
  GS_AX_ENTRY(NSAccessibilityRowHeaderUIElementsAttribute, accessibilityRowHeaderUIElements, setAccessibilityRowHeaderUIElements:, 'O');
  GS_AX_ENTRY(NSAccessibilitySelectedCellsAttribute, accessibilitySelectedCells, setAccessibilitySelectedCells:, 'O');
  GS_AX_ENTRY(NSAccessibilityVisibleCellsAttribute, accessibilityVisibleCells, setAccessibilityVisibleCells:, 'O');
  GS_AX_ENTRY(NSAccessibilityColumnHeaderUIElementsAttribute, accessibilityColumnHeaderUIElements, setAccessibilityColumnHeaderUIElements:, 'O');
  GS_AX_ENTRY(NSAccessibilityRowIndexRangeAttribute, accessibilityRowIndexRange, setAccessibilityRowIndexRange:, 'N');
  GS_AX_ENTRY(NSAccessibilityColumnIndexRangeAttribute, accessibilityColumnIndexRange, setAccessibilityColumnIndexRange:, 'N');
  GS_AX_ENTRY(NSAccessibilityInsertionPointLineNumberAttribute, accessibilityInsertionPointLineNumber, setAccessibilityInsertionPointLineNumber:, 'I');
  GS_AX_ENTRY(NSAccessibilitySharedTextUIElementsAttribute, accessibilitySharedTextUIElements, setAccessibilitySharedTextUIElements:, 'O');
  GS_AX_ENTRY(NSAccessibilitySharedCharacterRangeAttribute, accessibilitySharedCharacterRange, setAccessibilitySharedCharacterRange:, 'N');
  GS_AX_ENTRY(NSAccessibilityVisibleCharacterRangeAttribute, accessibilityVisibleCharacterRange, setAccessibilityVisibleCharacterRange:, 'N');
  GS_AX_ENTRY(NSAccessibilityNumberOfCharactersAttribute, accessibilityNumberOfCharacters, setAccessibilityNumberOfCharacters:, 'I');
  GS_AX_ENTRY(NSAccessibilitySelectedTextAttribute, accessibilitySelectedText, setAccessibilitySelectedText:, 'O');
  GS_AX_ENTRY(NSAccessibilitySelectedTextRangeAttribute, accessibilitySelectedTextRange, setAccessibilitySelectedTextRange:, 'N');
  GS_AX_ENTRY(NSAccessibilitySelectedTextRangesAttribute, accessibilitySelectedTextRanges, setAccessibilitySelectedTextRanges:, 'O');
  GS_AX_ENTRY(NSAccessibilityToolbarButtonAttribute, accessibilityToolbarButton, setAccessibilityToolbarButton:, 'O');
  GS_AX_ENTRY(NSAccessibilityModalAttribute, isAccessibilityModal, setAccessibilityModal:, 'B');
  GS_AX_ENTRY(NSAccessibilityProxyAttribute, accessibilityProxy, setAccessibilityProxy:, 'O');
  GS_AX_ENTRY(NSAccessibilityMainAttribute, isAccessibilityMain, setAccessibilityMain:, 'B');
  GS_AX_ENTRY(NSAccessibilityFullScreenButtonAttribute, accessibilityFullScreenButton, setAccessibilityFullScreenButton:, 'O');
  GS_AX_ENTRY(NSAccessibilityGrowAreaAttribute, accessibilityGrowArea, setAccessibilityGrowArea:, 'O');
  GS_AX_ENTRY(NSAccessibilityDocumentAttribute, accessibilityDocument, setAccessibilityDocument:, 'O');
  GS_AX_ENTRY(NSAccessibilityDefaultButtonAttribute, accessibilityDefaultButton, setAccessibilityDefaultButton:, 'O');
  GS_AX_ENTRY(NSAccessibilityCloseButtonAttribute, accessibilityCloseButton, setAccessibilityCloseButton:, 'O');
  GS_AX_ENTRY(NSAccessibilityZoomButtonAttribute, accessibilityZoomButton, setAccessibilityZoomButton:, 'O');
  GS_AX_ENTRY(NSAccessibilityMinimizeButtonAttribute, accessibilityMinimizeButton, setAccessibilityMinimizeButton:, 'O');
  GS_AX_ENTRY(NSAccessibilityMinimizedAttribute, isAccessibilityMinimized, setAccessibilityMinimized:, 'B');
    }
  return name == nil ? NULL : NSMapGet(attributes, name);
}

/* The value of an attribute, boxed as the informal protocol gives it. */
static id
getAttribute(id object, GSAXAttribute *a)
{
  IMP imp = [object methodForSelector: a->getter];

  switch (a->kind)
    {
      case 'O':
        return ((id (*)(id, SEL))imp)(object, a->getter);
      case 'B':
        return [NSNumber numberWithBool:
          ((BOOL (*)(id, SEL))imp)(object, a->getter)];
      case 'I':
        return [NSNumber numberWithInteger:
          ((NSInteger (*)(id, SEL))imp)(object, a->getter)];
      case 'F':
        return [NSNumber numberWithFloat:
          ((float (*)(id, SEL))imp)(object, a->getter)];
      case 'R':
        return [NSValue valueWithRect:
          ((NSRect (*)(id, SEL))imp)(object, a->getter)];
      case 'P':
        return [NSValue valueWithPoint:
          ((NSPoint (*)(id, SEL))imp)(object, a->getter)];
      case 'N':
        return [NSValue valueWithRange:
          ((NSRange (*)(id, SEL))imp)(object, a->getter)];
    }
  return nil;
}

static void
setAttribute(id object, GSAXAttribute *a, id value)
{
  IMP imp = [object methodForSelector: a->setter];

  switch (a->kind)
    {
      case 'O':
        ((void (*)(id, SEL, id))imp)(object, a->setter, value);
        break;
      case 'B':
        ((void (*)(id, SEL, BOOL))imp)(object, a->setter, [value boolValue]);
        break;
      case 'I':
        ((void (*)(id, SEL, NSInteger))imp)(object, a->setter,
                                            [value integerValue]);
        break;
      case 'F':
        ((void (*)(id, SEL, float))imp)(object, a->setter, [value floatValue]);
        break;
      case 'R':
        ((void (*)(id, SEL, NSRect))imp)(object, a->setter, [value rectValue]);
        break;
      case 'P':
        ((void (*)(id, SEL, NSPoint))imp)(object, a->setter,
                                          [value pointValue]);
        break;
      case 'N':
        ((void (*)(id, SEL, NSRange))imp)(object, a->setter,
                                          [value rangeValue]);
        break;
    }
}

/* The actions, by name. */
static SEL
actionSelector(NSString *action)
{
  static NSDictionary *actions = nil;

  if (actions == nil)
    {
      actions = [[NSDictionary alloc] initWithObjectsAndKeys:
        @"accessibilityPerformCancel", NSAccessibilityCancelAction,
        @"accessibilityPerformConfirm", NSAccessibilityConfirmAction,
        @"accessibilityPerformDecrement", NSAccessibilityDecrementAction,
        @"accessibilityPerformDelete", NSAccessibilityDeleteAction,
        @"accessibilityPerformIncrement", NSAccessibilityIncrementAction,
        @"accessibilityPerformPick", NSAccessibilityPickAction,
        @"accessibilityPerformPress", NSAccessibilityPressAction,
        @"accessibilityPerformRaise", NSAccessibilityRaiseAction,
        @"accessibilityPerformShowAlternateUI",
          NSAccessibilityShowAlternateUIAction,
        @"accessibilityPerformShowDefaultUI",
          NSAccessibilityShowDefaultUIAction,
        @"accessibilityPerformShowMenu", NSAccessibilityShowMenuAction,
        nil];
    }
  return action == nil ? NULL
    : NSSelectorFromString([actions objectForKey: action]);
}

/* What every object has: the values it was told, and the informal protocol
   on top of the NSAccessibility protocol.  On macOS, AppKit's classes have
   these; here every object does, so that any object an application makes
   an element can be one. */
@implementation NSObject (NSAccessibility)

- (BOOL) isAccessibilityElement
{
  return [stored(self, @"GSAXElement") boolValue];
}

- (void) setAccessibilityElement: (BOOL)flag
{
  store(self, @"GSAXElement", [NSNumber numberWithBool: flag]);
}

GS_AX_RECT(accessibilityFrame, setAccessibilityFrame, @"AXFrame")
GS_AX_BOOL(isAccessibilityFocused, setAccessibilityFocused, NSAccessibilityFocusedAttribute)
GS_AX_POINT(accessibilityActivationPoint, setAccessibilityActivationPoint, NSAccessibilityActivationPointAttribute)
GS_AX_OBJECT(id, accessibilityTopLevelUIElement, setAccessibilityTopLevelUIElement, NSAccessibilityTopLevelUIElementAttribute)
GS_AX_OBJECT(NSURL*, accessibilityURL, setAccessibilityURL, NSAccessibilityURLAttribute)
GS_AX_OBJECT(id, accessibilityValue, setAccessibilityValue, NSAccessibilityValueAttribute)
GS_AX_OBJECT(NSString*, accessibilityValueDescription, setAccessibilityValueDescription, NSAccessibilityValueDescriptionAttribute)
GS_AX_OBJECT(NSArray*, accessibilityVisibleChildren, setAccessibilityVisibleChildren, NSAccessibilityVisibleChildrenAttribute)
GS_AX_OBJECT(NSAccessibilitySubrole, accessibilitySubrole, setAccessibilitySubrole, NSAccessibilitySubroleAttribute)
GS_AX_OBJECT(NSString*, accessibilityTitle, setAccessibilityTitle, NSAccessibilityTitleAttribute)
GS_AX_OBJECT(id, accessibilityTitleUIElement, setAccessibilityTitleUIElement, NSAccessibilityTitleUIElementAttribute)
GS_AX_OBJECT(NSArray*, accessibilityNextContents, setAccessibilityNextContents, NSAccessibilityNextContentsAttribute)
GS_AX_INTEGER(NSAccessibilityOrientation, accessibilityOrientation, setAccessibilityOrientation, NSAccessibilityOrientationAttribute)
GS_AX_OBJECT(id, accessibilityOverflowButton, setAccessibilityOverflowButton, NSAccessibilityOverflowButtonAttribute)
GS_AX_OBJECT(id, accessibilityParent, setAccessibilityParent, NSAccessibilityParentAttribute)
GS_AX_OBJECT(NSString*, accessibilityPlaceholderValue, setAccessibilityPlaceholderValue, NSAccessibilityPlaceholderValueAttribute)
GS_AX_OBJECT(NSArray*, accessibilityPreviousContents, setAccessibilityPreviousContents, NSAccessibilityPreviousContentsAttribute)
GS_AX_OBJECT(NSAccessibilityRole, accessibilityRole, setAccessibilityRole, NSAccessibilityRoleAttribute)
GS_AX_OBJECT(NSString*, accessibilityRoleDescription, setAccessibilityRoleDescription, NSAccessibilityRoleDescriptionAttribute)
GS_AX_OBJECT(id, accessibilitySearchButton, setAccessibilitySearchButton, NSAccessibilitySearchButtonAttribute)
GS_AX_OBJECT(id, accessibilitySearchMenu, setAccessibilitySearchMenu, NSAccessibilitySearchMenuAttribute)
GS_AX_BOOL(isAccessibilitySelected, setAccessibilitySelected, NSAccessibilitySelectedAttribute)
GS_AX_OBJECT(NSArray*, accessibilitySelectedChildren, setAccessibilitySelectedChildren, NSAccessibilitySelectedChildrenAttribute)
GS_AX_OBJECT(NSArray*, accessibilityServesAsTitleForUIElements, setAccessibilityServesAsTitleForUIElements, NSAccessibilityServesAsTitleForUIElementsAttribute)
GS_AX_OBJECT(id, accessibilityShownMenu, setAccessibilityShownMenu, NSAccessibilityShownMenuAttribute)
GS_AX_OBJECT(id, accessibilityMinValue, setAccessibilityMinValue, NSAccessibilityMinValueAttribute)
GS_AX_OBJECT(id, accessibilityMaxValue, setAccessibilityMaxValue, NSAccessibilityMaxValueAttribute)
GS_AX_OBJECT(NSArray*, accessibilityLinkedUIElements, setAccessibilityLinkedUIElements, NSAccessibilityLinkedUIElementsAttribute)
GS_AX_OBJECT(id, accessibilityWindow, setAccessibilityWindow, NSAccessibilityWindowAttribute)
GS_AX_OBJECT(NSString*, accessibilityIdentifier, setAccessibilityIdentifier, NSAccessibilityIdentifierAttribute)
GS_AX_OBJECT(NSString*, accessibilityHelp, setAccessibilityHelp, NSAccessibilityHelpAttribute)
GS_AX_OBJECT(NSString*, accessibilityFilename, setAccessibilityFilename, NSAccessibilityFilenameAttribute)
GS_AX_BOOL(isAccessibilityExpanded, setAccessibilityExpanded, NSAccessibilityExpandedAttribute)
GS_AX_BOOL(isAccessibilityEdited, setAccessibilityEdited, NSAccessibilityEditedAttribute)
GS_AX_BOOL(isAccessibilityEnabled, setAccessibilityEnabled, NSAccessibilityEnabledAttribute)
GS_AX_OBJECT(NSArray*, accessibilityChildren, setAccessibilityChildren, NSAccessibilityChildrenAttribute)
GS_AX_OBJECT(NSArray*, accessibilityChildrenInNavigationOrder, setAccessibilityChildrenInNavigationOrder, @"AXChildrenInNavigationOrder")
GS_AX_OBJECT(id, accessibilityClearButton, setAccessibilityClearButton, NSAccessibilityClearButtonAttribute)
GS_AX_OBJECT(id, accessibilityCancelButton, setAccessibilityCancelButton, NSAccessibilityCancelButtonAttribute)
GS_AX_BOOL(isAccessibilityProtectedContent, setAccessibilityProtectedContent, @"AXProtectedContent")
GS_AX_OBJECT(NSArray*, accessibilityContents, setAccessibilityContents, NSAccessibilityContentsAttribute)
GS_AX_OBJECT(NSString*, accessibilityLabel, setAccessibilityLabel, NSAccessibilityDescriptionAttribute)
GS_AX_BOOL(isAccessibilityAlternateUIVisible, setAccessibilityAlternateUIVisible, NSAccessibilityAlternateUIVisibleAttribute)
GS_AX_OBJECT(NSArray*, accessibilitySharedFocusElements, setAccessibilitySharedFocusElements, NSAccessibilitySharedFocusElementsAttribute)
GS_AX_BOOL(isAccessibilityRequired, setAccessibilityRequired, @"AXRequired")
GS_AX_OBJECT(NSArray*, accessibilityCustomRotors, setAccessibilityCustomRotors, @"AXCustomRotors")
GS_AX_OBJECT(NSArray*, accessibilityCustomActions, setAccessibilityCustomActions, @"AXCustomActions")
GS_AX_OBJECT(id, accessibilityApplicationFocusedUIElement, setAccessibilityApplicationFocusedUIElement, @"AXApplicationFocusedUIElement")
GS_AX_OBJECT(id, accessibilityMainWindow, setAccessibilityMainWindow, NSAccessibilityMainWindowAttribute)
GS_AX_BOOL(isAccessibilityHidden, setAccessibilityHidden, NSAccessibilityHiddenAttribute)
GS_AX_BOOL(isAccessibilityFrontmost, setAccessibilityFrontmost, NSAccessibilityFrontmostAttribute)
GS_AX_OBJECT(id, accessibilityFocusedWindow, setAccessibilityFocusedWindow, NSAccessibilityFocusedWindowAttribute)
GS_AX_OBJECT(NSArray*, accessibilityWindows, setAccessibilityWindows, NSAccessibilityWindowsAttribute)
GS_AX_OBJECT(id, accessibilityExtrasMenuBar, setAccessibilityExtrasMenuBar, NSAccessibilityExtrasMenuBarAttribute)
GS_AX_OBJECT(id, accessibilityMenuBar, setAccessibilityMenuBar, NSAccessibilityMenuBarAttribute)
GS_AX_OBJECT(NSArray*, accessibilityColumnTitles, setAccessibilityColumnTitles, NSAccessibilityColumnTitlesAttribute)
GS_AX_BOOL(isAccessibilityOrderedByRow, setAccessibilityOrderedByRow, NSAccessibilityOrderedByRowAttribute)
GS_AX_INTEGER(NSAccessibilityUnits, accessibilityHorizontalUnits, setAccessibilityHorizontalUnits, NSAccessibilityHorizontalUnitsAttribute)
GS_AX_INTEGER(NSAccessibilityUnits, accessibilityVerticalUnits, setAccessibilityVerticalUnits, NSAccessibilityVerticalUnitsAttribute)
GS_AX_OBJECT(NSString*, accessibilityHorizontalUnitDescription, setAccessibilityHorizontalUnitDescription, NSAccessibilityHorizontalUnitDescriptionAttribute)
GS_AX_OBJECT(NSString*, accessibilityVerticalUnitDescription, setAccessibilityVerticalUnitDescription, NSAccessibilityVerticalUnitDescriptionAttribute)
GS_AX_OBJECT(NSArray*, accessibilityHandles, setAccessibilityHandles, NSAccessibilityHandlesAttribute)
GS_AX_OBJECT(id, accessibilityWarningValue, setAccessibilityWarningValue, NSAccessibilityWarningValueAttribute)
GS_AX_OBJECT(id, accessibilityCriticalValue, setAccessibilityCriticalValue, NSAccessibilityCriticalValueAttribute)
GS_AX_BOOL(isAccessibilityDisclosed, setAccessibilityDisclosed, NSAccessibilityDisclosingAttribute)
GS_AX_OBJECT(id, accessibilityDisclosedByRow, setAccessibilityDisclosedByRow, NSAccessibilityDisclosedByRowAttribute)
GS_AX_OBJECT(id, accessibilityDisclosedRows, setAccessibilityDisclosedRows, NSAccessibilityDisclosedRowsAttribute)
GS_AX_INTEGER(NSInteger, accessibilityDisclosureLevel, setAccessibilityDisclosureLevel, NSAccessibilityDisclosureLevelAttribute)
GS_AX_OBJECT(NSArray*, accessibilityMarkerUIElements, setAccessibilityMarkerUIElements, NSAccessibilityMarkerUIElementsAttribute)
GS_AX_OBJECT(id, accessibilityMarkerValues, setAccessibilityMarkerValues, NSAccessibilityMarkerValuesAttribute)
GS_AX_OBJECT(id, accessibilityMarkerGroupUIElement, setAccessibilityMarkerGroupUIElement, NSAccessibilityMarkerGroupUIElementAttribute)
GS_AX_INTEGER(NSAccessibilityUnits, accessibilityUnits, setAccessibilityUnits, NSAccessibilityUnitsAttribute)
GS_AX_OBJECT(NSString*, accessibilityUnitDescription, setAccessibilityUnitDescription, NSAccessibilityUnitDescriptionAttribute)
GS_AX_INTEGER(NSAccessibilityRulerMarkerType, accessibilityRulerMarkerType, setAccessibilityRulerMarkerType, NSAccessibilityMarkerTypeAttribute)
GS_AX_OBJECT(NSString*, accessibilityMarkerTypeDescription, setAccessibilityMarkerTypeDescription, NSAccessibilityMarkerTypeDescriptionAttribute)
GS_AX_OBJECT(id, accessibilityHorizontalScrollBar, setAccessibilityHorizontalScrollBar, NSAccessibilityHorizontalScrollBarAttribute)
GS_AX_OBJECT(id, accessibilityVerticalScrollBar, setAccessibilityVerticalScrollBar, NSAccessibilityVerticalScrollBarAttribute)
GS_AX_OBJECT(NSArray*, accessibilityAllowedValues, setAccessibilityAllowedValues, NSAccessibilityAllowedValuesAttribute)
GS_AX_OBJECT(NSArray*, accessibilityLabelUIElements, setAccessibilityLabelUIElements, NSAccessibilityLabelUIElementsAttribute)
GS_AX_FLOAT(accessibilityLabelValue, setAccessibilityLabelValue, NSAccessibilityLabelValueAttribute)
GS_AX_OBJECT(NSArray*, accessibilitySplitters, setAccessibilitySplitters, NSAccessibilitySplittersAttribute)
GS_AX_OBJECT(id, accessibilityDecrementButton, setAccessibilityDecrementButton, NSAccessibilityDecrementButtonAttribute)
GS_AX_OBJECT(id, accessibilityIncrementButton, setAccessibilityIncrementButton, NSAccessibilityIncrementButtonAttribute)
GS_AX_OBJECT(NSArray*, accessibilityTabs, setAccessibilityTabs, NSAccessibilityTabsAttribute)
GS_AX_OBJECT(id, accessibilityHeader, setAccessibilityHeader, NSAccessibilityHeaderAttribute)
GS_AX_INTEGER(NSInteger, accessibilityColumnCount, setAccessibilityColumnCount, NSAccessibilityColumnCountAttribute)
GS_AX_INTEGER(NSInteger, accessibilityRowCount, setAccessibilityRowCount, NSAccessibilityRowCountAttribute)
GS_AX_INTEGER(NSInteger, accessibilityIndex, setAccessibilityIndex, NSAccessibilityIndexAttribute)
GS_AX_OBJECT(NSArray*, accessibilityColumns, setAccessibilityColumns, NSAccessibilityColumnsAttribute)
GS_AX_OBJECT(NSArray*, accessibilityRows, setAccessibilityRows, NSAccessibilityRowsAttribute)
GS_AX_OBJECT(NSArray*, accessibilityVisibleRows, setAccessibilityVisibleRows, NSAccessibilityVisibleRowsAttribute)
GS_AX_OBJECT(NSArray*, accessibilitySelectedRows, setAccessibilitySelectedRows, NSAccessibilitySelectedRowsAttribute)
GS_AX_OBJECT(NSArray*, accessibilityVisibleColumns, setAccessibilityVisibleColumns, NSAccessibilityVisibleColumnsAttribute)
GS_AX_OBJECT(NSArray*, accessibilitySelectedColumns, setAccessibilitySelectedColumns, NSAccessibilitySelectedColumnsAttribute)
GS_AX_INTEGER(NSAccessibilitySortDirection, accessibilitySortDirection, setAccessibilitySortDirection, NSAccessibilitySortDirectionAttribute)
GS_AX_OBJECT(NSArray*, accessibilityRowHeaderUIElements, setAccessibilityRowHeaderUIElements, NSAccessibilityRowHeaderUIElementsAttribute)
GS_AX_OBJECT(NSArray*, accessibilitySelectedCells, setAccessibilitySelectedCells, NSAccessibilitySelectedCellsAttribute)
GS_AX_OBJECT(NSArray*, accessibilityVisibleCells, setAccessibilityVisibleCells, NSAccessibilityVisibleCellsAttribute)
GS_AX_OBJECT(NSArray*, accessibilityColumnHeaderUIElements, setAccessibilityColumnHeaderUIElements, NSAccessibilityColumnHeaderUIElementsAttribute)
GS_AX_RANGE(accessibilityRowIndexRange, setAccessibilityRowIndexRange, NSAccessibilityRowIndexRangeAttribute)
GS_AX_RANGE(accessibilityColumnIndexRange, setAccessibilityColumnIndexRange, NSAccessibilityColumnIndexRangeAttribute)
GS_AX_INTEGER(NSInteger, accessibilityInsertionPointLineNumber, setAccessibilityInsertionPointLineNumber, NSAccessibilityInsertionPointLineNumberAttribute)
GS_AX_OBJECT(NSArray*, accessibilitySharedTextUIElements, setAccessibilitySharedTextUIElements, NSAccessibilitySharedTextUIElementsAttribute)
GS_AX_RANGE(accessibilitySharedCharacterRange, setAccessibilitySharedCharacterRange, NSAccessibilitySharedCharacterRangeAttribute)
GS_AX_RANGE(accessibilityVisibleCharacterRange, setAccessibilityVisibleCharacterRange, NSAccessibilityVisibleCharacterRangeAttribute)
GS_AX_INTEGER(NSInteger, accessibilityNumberOfCharacters, setAccessibilityNumberOfCharacters, NSAccessibilityNumberOfCharactersAttribute)
GS_AX_OBJECT(NSString*, accessibilitySelectedText, setAccessibilitySelectedText, NSAccessibilitySelectedTextAttribute)
GS_AX_RANGE(accessibilitySelectedTextRange, setAccessibilitySelectedTextRange, NSAccessibilitySelectedTextRangeAttribute)
GS_AX_OBJECT(NSArray*, accessibilitySelectedTextRanges, setAccessibilitySelectedTextRanges, NSAccessibilitySelectedTextRangesAttribute)
GS_AX_OBJECT(id, accessibilityToolbarButton, setAccessibilityToolbarButton, NSAccessibilityToolbarButtonAttribute)
GS_AX_BOOL(isAccessibilityModal, setAccessibilityModal, NSAccessibilityModalAttribute)
GS_AX_OBJECT(id, accessibilityProxy, setAccessibilityProxy, NSAccessibilityProxyAttribute)
GS_AX_BOOL(isAccessibilityMain, setAccessibilityMain, NSAccessibilityMainAttribute)
GS_AX_OBJECT(id, accessibilityFullScreenButton, setAccessibilityFullScreenButton, NSAccessibilityFullScreenButtonAttribute)
GS_AX_OBJECT(id, accessibilityGrowArea, setAccessibilityGrowArea, NSAccessibilityGrowAreaAttribute)
GS_AX_OBJECT(NSString*, accessibilityDocument, setAccessibilityDocument, NSAccessibilityDocumentAttribute)
GS_AX_OBJECT(id, accessibilityDefaultButton, setAccessibilityDefaultButton, NSAccessibilityDefaultButtonAttribute)
GS_AX_OBJECT(id, accessibilityCloseButton, setAccessibilityCloseButton, NSAccessibilityCloseButtonAttribute)
GS_AX_OBJECT(id, accessibilityZoomButton, setAccessibilityZoomButton, NSAccessibilityZoomButtonAttribute)
GS_AX_OBJECT(id, accessibilityMinimizeButton, setAccessibilityMinimizeButton, NSAccessibilityMinimizeButtonAttribute)
GS_AX_BOOL(isAccessibilityMinimized, setAccessibilityMinimized, NSAccessibilityMinimizedAttribute)

- (BOOL) accessibilityPerformCancel { return NO; }
- (BOOL) accessibilityPerformConfirm { return NO; }
- (BOOL) accessibilityPerformDecrement { return NO; }
- (BOOL) accessibilityPerformDelete { return NO; }
- (BOOL) accessibilityPerformIncrement { return NO; }
- (BOOL) accessibilityPerformPick { return NO; }
- (BOOL) accessibilityPerformPress { return NO; }
- (BOOL) accessibilityPerformRaise { return NO; }
- (BOOL) accessibilityPerformShowAlternateUI { return NO; }
- (BOOL) accessibilityPerformShowDefaultUI { return NO; }
- (BOOL) accessibilityPerformShowMenu { return NO; }

- (BOOL) isAccessibilitySelectorAllowed: (SEL)selector
{
  return YES;
}

- (id) accessibilityCellForColumn: (NSInteger)column row: (NSInteger)row
{
  return nil;
}

- (NSInteger) accessibilityLineForIndex: (NSInteger)index
{
  return 0;
}

- (NSRange) accessibilityRangeForLine: (NSInteger)line
{
  return NSMakeRange(NSNotFound, 0);
}

- (NSString *) accessibilityStringForRange: (NSRange)range
{
  return nil;
}

- (NSRange) accessibilityRangeForPosition: (NSPoint)point
{
  return NSMakeRange(NSNotFound, 0);
}

- (NSRange) accessibilityRangeForIndex: (NSInteger)index
{
  return NSMakeRange(NSNotFound, 0);
}

- (NSRect) accessibilityFrameForRange: (NSRange)range
{
  return NSZeroRect;
}

- (NSData *) accessibilityRTFForRange: (NSRange)range
{
  return nil;
}

- (NSRange) accessibilityStyleRangeForIndex: (NSInteger)index
{
  return NSMakeRange(NSNotFound, 0);
}

- (NSAttributedString *) accessibilityAttributedStringForRange: (NSRange)range
{
  return nil;
}

- (NSPoint) accessibilityLayoutPointForScreenPoint: (NSPoint)point
{
  return point;
}

- (NSSize) accessibilityLayoutSizeForScreenSize: (NSSize)size
{
  return size;
}

- (NSPoint) accessibilityScreenPointForLayoutPoint: (NSPoint)point
{
  return point;
}

- (NSSize) accessibilityScreenSizeForLayoutSize: (NSSize)size
{
  return size;
}

/* The informal protocol */

- (NSArray *) accessibilityAttributeNames
{
  NSMutableArray *names = [NSMutableArray arrayWithObjects:
    NSAccessibilityRoleAttribute, NSAccessibilityRoleDescriptionAttribute,
    NSAccessibilityParentAttribute, NSAccessibilityChildrenAttribute,
    NSAccessibilityWindowAttribute, NSAccessibilityTopLevelUIElementAttribute,
    NSAccessibilityPositionAttribute, NSAccessibilitySizeAttribute,
    NSAccessibilityEnabledAttribute, NSAccessibilityFocusedAttribute, nil];
  NSEnumerator *e = [storage(self, NO) keyEnumerator];
  NSString *name;

  while ((name = [e nextObject]) != nil)
    {
      if (attributeNamed(name) != NULL && ![names containsObject: name])
        {
          [names addObject: name];
        }
    }
  return names;
}

- (id) accessibilityAttributeValue: (NSString *)attribute
{
  GSAXAttribute *a;

  if ([attribute isEqualToString: NSAccessibilityPositionAttribute])
    {
      return [NSValue valueWithPoint: [self accessibilityFrame].origin];
    }
  if ([attribute isEqualToString: NSAccessibilitySizeAttribute])
    {
      return [NSValue valueWithSize: [self accessibilityFrame].size];
    }
  if ([attribute isEqualToString: NSAccessibilityRoleDescriptionAttribute]
      && [self accessibilityRoleDescription] == nil)
    {
      return NSAccessibilityRoleDescriptionForUIElement(self);
    }
  if ((a = attributeNamed(attribute)) != NULL)
    {
      return getAttribute(self, a);
    }
  return nil;
}

- (BOOL) accessibilityIsAttributeSettable: (NSString *)attribute
{
  return NO;
}

- (void) accessibilitySetValue: (id)value forAttribute: (NSString *)attribute
{
  GSAXAttribute *a = attributeNamed(attribute);

  if (a != NULL)
    {
      setAttribute(self, a, value);
    }
}

- (NSArray *) accessibilityParameterizedAttributeNames
{
  return [NSArray array];
}

- (id) accessibilityAttributeValue: (NSString *)attribute
                      forParameter: (id)parameter
{
  if ([attribute isEqualToString:
    NSAccessibilityStringForRangeParameterizedAttribute])
    {
      return [self accessibilityStringForRange: [parameter rangeValue]];
    }
  if ([attribute isEqualToString:
    NSAccessibilityAttributedStringForRangeParameterizedAttribute])
    {
      return [self accessibilityAttributedStringForRange:
        [parameter rangeValue]];
    }
  if ([attribute isEqualToString:
    NSAccessibilityRTFForRangeParameterizedAttribute])
    {
      return [self accessibilityRTFForRange: [parameter rangeValue]];
    }
  if ([attribute isEqualToString:
    NSAccessibilityBoundsForRangeParameterizedAttribute])
    {
      return [NSValue valueWithRect:
        [self accessibilityFrameForRange: [parameter rangeValue]]];
    }
  if ([attribute isEqualToString:
    NSAccessibilityLineForIndexParameterizedAttribute])
    {
      return [NSNumber numberWithInteger:
        [self accessibilityLineForIndex: [parameter integerValue]]];
    }
  if ([attribute isEqualToString:
    NSAccessibilityRangeForLineParameterizedAttribute])
    {
      return [NSValue valueWithRange:
        [self accessibilityRangeForLine: [parameter integerValue]]];
    }
  if ([attribute isEqualToString:
    NSAccessibilityRangeForPositionParameterizedAttribute])
    {
      return [NSValue valueWithRange:
        [self accessibilityRangeForPosition: [parameter pointValue]]];
    }
  if ([attribute isEqualToString:
    NSAccessibilityRangeForIndexParameterizedAttribute])
    {
      return [NSValue valueWithRange:
        [self accessibilityRangeForIndex: [parameter integerValue]]];
    }
  if ([attribute isEqualToString:
    NSAccessibilityStyleRangeForIndexParameterizedAttribute])
    {
      return [NSValue valueWithRange:
        [self accessibilityStyleRangeForIndex: [parameter integerValue]]];
    }
  return nil;
}

- (NSArray *) accessibilityActionNames
{
  return [NSArray array];
}

- (NSString *) accessibilityActionDescription: (NSString *)action
{
  return NSAccessibilityActionDescription(action);
}

- (void) accessibilityPerformAction: (NSString *)action
{
  SEL selector = actionSelector(action);

  if (selector != NULL && [self respondsToSelector: selector])
    {
      ((BOOL (*)(id, SEL))[self methodForSelector: selector])(self, selector);
    }
}

- (BOOL) accessibilityIsIgnored
{
  return ![self isAccessibilityElement];
}

- (id) accessibilityHitTest: (NSPoint)point
{
  return self;
}

- (id) accessibilityFocusedUIElement
{
  return self;
}

- (NSUInteger) accessibilityIndexOfChild: (id)child
{
  return [[self accessibilityAttributeValue: NSAccessibilityChildrenAttribute]
    indexOfObjectIdenticalTo: child];
}

- (NSUInteger) accessibilityArrayAttributeCount: (NSString *)attribute
{
  return [[self accessibilityAttributeValue: attribute] count];
}

- (NSArray *) accessibilityArrayAttributeValues: (NSString *)attribute
                                          index: (NSUInteger)index
                                       maxCount: (NSUInteger)maxCount
{
  NSArray *values = [self accessibilityAttributeValue: attribute];
  NSUInteger count = [values count];

  if (index >= count)
    {
      return [NSArray array];
    }
  return [values subarrayWithRange:
    NSMakeRange(index, MIN(maxCount, count - index))];
}

- (BOOL) accessibilityNotifiesWhenDestroyed
{
  return NO;
}

@end

/* What AppKit's classes are to assistive applications, unless they were
   told otherwise. */

#define STORED_OR(key, value) \
  do { id v_ = stored(self, key); if (v_ != nil) return v_; return (value); } \
  while (0)
#define STORED_BOOL_OR(key, value) \
  do { id v_ = stored(self, key); \
       if (v_ != nil) return [v_ boolValue]; return (value); } while (0)

@implementation NSView (NSAccessibilityDefaults)

- (NSRect) accessibilityFrame
{
  id v = stored(self, @"AXFrame");

  if (v != nil)
    {
      return [v rectValue];
    }
  return NSAccessibilityFrameInView(self, [self bounds]);
}

- (id) accessibilityParent
{
  /* The window's frame view, which holds its content view, isn't an
     element: the content view's parent is the window. */
  NSWindow *window = [self window];

  STORED_OR(NSAccessibilityParentAttribute,
    ([self superview] == nil || [window contentView] == self)
    ? (id)window : (id)[self superview]);
}

- (NSArray *) accessibilityChildren
{
  STORED_OR(NSAccessibilityChildrenAttribute, [self subviews]);
}

- (id) accessibilityWindow
{
  STORED_OR(NSAccessibilityWindowAttribute, [self window]);
}

- (id) accessibilityTopLevelUIElement
{
  STORED_OR(NSAccessibilityTopLevelUIElementAttribute, [self window]);
}

- (BOOL) isAccessibilityFocused
{
  STORED_BOOL_OR(NSAccessibilityFocusedAttribute,
    [[self window] firstResponder] == self);
}

- (BOOL) isAccessibilityHidden
{
  STORED_BOOL_OR(NSAccessibilityHiddenAttribute,
    [self isHiddenOrHasHiddenAncestor]);
}

- (BOOL) isAccessibilityEnabled
{
  STORED_BOOL_OR(NSAccessibilityEnabledAttribute, YES);
}

@end

@implementation NSControl (NSAccessibilityDefaults)

- (BOOL) isAccessibilityElement
{
  STORED_BOOL_OR(@"GSAXElement", YES);
}

- (BOOL) isAccessibilityEnabled
{
  STORED_BOOL_OR(NSAccessibilityEnabledAttribute, [self isEnabled]);
}

- (id) accessibilityValue
{
  STORED_OR(NSAccessibilityValueAttribute, [self objectValue]);
}

@end

@implementation NSButton (NSAccessibilityDefaults)

- (NSAccessibilityRole) accessibilityRole
{
  STORED_OR(NSAccessibilityRoleAttribute, NSAccessibilityButtonRole);
}

- (NSString *) accessibilityTitle
{
  STORED_OR(NSAccessibilityTitleAttribute, [self title]);
}

- (NSArray *) accessibilityActionNames
{
  return [NSArray arrayWithObject: NSAccessibilityPressAction];
}

@end

@implementation NSTextField (NSAccessibilityDefaults)

- (NSAccessibilityRole) accessibilityRole
{
  STORED_OR(NSAccessibilityRoleAttribute, [self isEditable]
    ? NSAccessibilityTextFieldRole : NSAccessibilityStaticTextRole);
}

- (id) accessibilityValue
{
  STORED_OR(NSAccessibilityValueAttribute, [self stringValue]);
}

@end

@implementation NSCell (NSAccessibilityDefaults)

- (id) accessibilityParent
{
  STORED_OR(NSAccessibilityParentAttribute, [self controlView]);
}

@end

@implementation NSWindow (NSAccessibilityDefaults)

- (BOOL) isAccessibilityElement
{
  STORED_BOOL_OR(@"GSAXElement", YES);
}

- (NSAccessibilityRole) accessibilityRole
{
  STORED_OR(NSAccessibilityRoleAttribute, NSAccessibilityWindowRole);
}

- (NSString *) accessibilityTitle
{
  STORED_OR(NSAccessibilityTitleAttribute, [self title]);
}

- (NSRect) accessibilityFrame
{
  id v = stored(self, @"AXFrame");

  return v != nil ? [v rectValue] : [self frame];
}

- (id) accessibilityParent
{
  STORED_OR(NSAccessibilityParentAttribute, NSApp);
}

- (NSArray *) accessibilityChildren
{
  STORED_OR(NSAccessibilityChildrenAttribute, [self contentView] != nil
    ? [NSArray arrayWithObject: [self contentView]] : [NSArray array]);
}

- (id) accessibilityWindow
{
  STORED_OR(NSAccessibilityWindowAttribute, self);
}

- (id) accessibilityTopLevelUIElement
{
  STORED_OR(NSAccessibilityTopLevelUIElementAttribute, self);
}

- (BOOL) isAccessibilityMain
{
  STORED_BOOL_OR(NSAccessibilityMainAttribute, [self isMainWindow]);
}

- (BOOL) isAccessibilityMinimized
{
  STORED_BOOL_OR(NSAccessibilityMinimizedAttribute, [self isMiniaturized]);
}

- (BOOL) isAccessibilityFocused
{
  STORED_BOOL_OR(NSAccessibilityFocusedAttribute, [self isKeyWindow]);
}

@end

@implementation NSApplication (NSAccessibilityDefaults)

- (BOOL) isAccessibilityElement
{
  STORED_BOOL_OR(@"GSAXElement", YES);
}

- (NSAccessibilityRole) accessibilityRole
{
  STORED_OR(NSAccessibilityRoleAttribute, NSAccessibilityApplicationRole);
}

- (NSArray *) accessibilityChildren
{
  STORED_OR(NSAccessibilityChildrenAttribute, [self windows]);
}

- (NSArray *) accessibilityWindows
{
  STORED_OR(NSAccessibilityWindowsAttribute, [self windows]);
}

- (id) accessibilityMainWindow
{
  STORED_OR(NSAccessibilityMainWindowAttribute, [self mainWindow]);
}

- (id) accessibilityFocusedWindow
{
  STORED_OR(NSAccessibilityFocusedWindowAttribute, [self keyWindow]);
}

- (id) accessibilityMenuBar
{
  STORED_OR(NSAccessibilityMenuBarAttribute, [self mainMenu]);
}

- (BOOL) isAccessibilityFrontmost
{
  STORED_BOOL_OR(NSAccessibilityFrontmostAttribute, [self isActive]);
}

@end

NSRect
NSAccessibilityFrameInView(NSView *parentView, NSRect frame)
{
  NSWindow *window = [parentView window];
  NSRect r = [parentView convertRect: frame toView: nil];

  return window != nil ? [window convertRectToScreen: r] : r;
}

NSPoint
NSAccessibilityPointInView(NSView *parentView, NSPoint point)
{
  NSRect r = NSAccessibilityFrameInView(parentView,
    NSMakeRect(point.x, point.y, 0, 0));

  return r.origin;
}
