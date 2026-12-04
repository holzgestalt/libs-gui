/* Implementation of class NSAppearance
   Copyright (C) 2020 Free Software Foundation, Inc.
   
   By: Gregory John Casamento
   Date: Wed Jan 15 07:03:39 EST 2020

   This file is part of the GNUstep Library.
   
   This library is free software; you can redistribute it and/or
   modify it under the terms of the GNU Lesser General Public
   License as published by the Free Software Foundation; either
   version 2 of the License, or (at your option) any later version.
   
   This library is distributed in the hope that it will be useful,
   but WITHOUT ANY WARRANTY; without even the implied warranty of
   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
   Lesser General Public License for more details.
   
   You should have received a copy of the GNU Lesser General Public
   License along with this library; if not, write to the Free
   Software Foundation, Inc., 51 Franklin Street, Fifth Floor,
   Boston, MA 02110 USA.
*/

#import <Foundation/NSArchiver.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSException.h>
#import <Foundation/NSThread.h>

#import "AppKit/NSAppearance.h"
#import "NSAppearancePrivate.h"

NSAppearance *__currentAppearance = nil;

/* The thread dictionary's key for the appearance that a view or
   -performAsCurrentDrawingAppearance: draws with. */
static NSString * const GSDrawingAppearanceKey = @"GSDrawingAppearance";

@implementation NSAppearance

// Creating an appearance...
+ (instancetype) appearanceNamed: (NSString *)name
{
  return AUTORELEASE([[NSAppearance alloc] initWithAppearanceNamed: name
                                                            bundle: nil]);
}

- (instancetype) initWithAppearanceNamed: (NSString *)name bundle: (NSBundle *)bundle
{
  self = [super init];
  if (self)
    {
      ASSIGNCOPY(_name, name);
      _allowsVibrancy
        = [name isEqualToString: NSAppearanceNameVibrantLight]
        || [name isEqualToString: NSAppearanceNameVibrantDark]
        || [name isEqualToString:
             NSAppearanceNameAccessibilityHighContrastVibrantLight]
        || [name isEqualToString:
             NSAppearanceNameAccessibilityHighContrastVibrantDark];
    }
  return self;
}

- (instancetype) initWithCoder: (NSCoder *)coder
{
  if ([coder allowsKeyedCoding])
    {
      /* The name carries the vibrancy with it, so the designated initialiser
         works the rest out. */
      return [self initWithAppearanceNamed:
        [coder decodeObjectForKey: @"NSAppearanceName"]
                                    bundle: nil];
    }

  self = [super init];
  if (self != nil)
    {
      ASSIGN(_name, [coder decodeObject]);
      [coder decodeValueOfObjCType: @encode(BOOL) at: &_allowsVibrancy];
    }
  return self;
}

- (void) encodeWithCoder: (NSCoder *)coder
{
  if ([coder allowsKeyedCoding])
    {
      [coder encodeObject: _name forKey: @"NSAppearanceName"];
    }
  else
    {
      [coder encodeObject: _name];
      [coder encodeValueOfObjCType: @encode(BOOL) at: &_allowsVibrancy];
    }
}

- (void) dealloc
{
  RELEASE(_name);
  [super dealloc];
}

// Getting the appearance name
- (NSString *) name
{
  return _name;
}

/* The appearance a vibrant appearance is a variant of.  Anything else stands
   for itself, so it only ever matches its own name. */
- (NSAppearanceName) _baseAppearanceName
{
  if ([_name isEqualToString: NSAppearanceNameVibrantLight]
    || [_name isEqualToString:
         NSAppearanceNameAccessibilityHighContrastVibrantLight])
    {
      return NSAppearanceNameAqua;
    }
  if ([_name isEqualToString: NSAppearanceNameVibrantDark]
    || [_name isEqualToString:
         NSAppearanceNameAccessibilityHighContrastVibrantDark])
    {
      return NSAppearanceNameDarkAqua;
    }
  return _name;
}

// Determining the most appropriate appearance
- (NSAppearanceName) bestMatchFromAppearancesWithNames: (NSArray *)appearances
{
  NSAppearanceName base;

  if ([appearances containsObject: _name])
    {
      return _name;
    }

  base = [self _baseAppearanceName];
  if (base != nil && [appearances containsObject: base])
    {
      return base;
    }

  return nil;
}

// Getting and setting the appearance
+ (void) setCurrentAppearance: (NSAppearance *)appearance
{
  if (appearance != nil
    && [[[NSThread currentThread] threadDictionary]
      objectForKey: GSDrawingAppearanceKey] != nil)
    {
      /* Until the view or block that is drawing is done */
      [self _setDrawingAppearance: appearance];
      return;
    }
  ASSIGN(__currentAppearance, appearance);
}

+ (NSAppearance *) currentAppearance
{
  NSAppearance *drawing = [[[NSThread currentThread] threadDictionary]
    objectForKey: GSDrawingAppearanceKey];

  return drawing != nil ? drawing : [self _defaultAppearance];
}

+ (NSAppearance *) currentDrawingAppearance
{
  return [self currentAppearance];
}

- (void) performAsCurrentDrawingAppearance: (GSAppearanceDrawingBlock)block
{
  NSAppearance *previous = [NSAppearance _setDrawingAppearance: self];

  NS_DURING
    {
      CALL_BLOCK_NO_ARGS(block);
    }
  NS_HANDLER
    {
      [NSAppearance _setDrawingAppearance: previous];
      [localException raise];
    }
  NS_ENDHANDLER
  [NSAppearance _setDrawingAppearance: previous];
}

// Managing vibrancy
- (BOOL) allowsVibrancy
{
  return _allowsVibrancy;
}

@end

@implementation NSAppearance (GNUstepPrivate)

+ (NSAppearance *) _defaultAppearance
{
  static NSAppearance *light = nil;
  static NSAppearance *dark = nil;

  if (__currentAppearance != nil)
    {
      return __currentAppearance;
    }
  if ([NSColor _systemColorsAreDark])
    {
      if (dark == nil)
        {
          dark = [[NSAppearance alloc]
            initWithAppearanceNamed: NSAppearanceNameDarkAqua
                             bundle: nil];
        }
      return dark;
    }
  if (light == nil)
    {
      light = [[NSAppearance alloc]
        initWithAppearanceNamed: NSAppearanceNameAqua
                         bundle: nil];
    }
  return light;
}

+ (NSAppearance *) _setDrawingAppearance: (NSAppearance *)appearance
{
  NSMutableDictionary *threadDict = [[NSThread currentThread] threadDictionary];
  NSAppearance *previous
    = AUTORELEASE(RETAIN([threadDict objectForKey: GSDrawingAppearanceKey]));

  if (appearance != nil)
    {
      [threadDict setObject: appearance forKey: GSDrawingAppearanceKey];
    }
  else
    {
      [threadDict removeObjectForKey: GSDrawingAppearanceKey];
    }
  return previous;
}

- (BOOL) _isDark
{
  return [_name isEqualToString: NSAppearanceNameDarkAqua]
    || [_name isEqualToString: NSAppearanceNameVibrantDark]
    || [_name isEqualToString:
         NSAppearanceNameAccessibilityHighContrastDarkAqua]
    || [_name isEqualToString:
         NSAppearanceNameAccessibilityHighContrastVibrantDark];
}

@end
