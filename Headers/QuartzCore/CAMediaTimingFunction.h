/*
   A cubic Bézier timing function for animations.

   Copyright (C) 2026 Free Software Foundation, Inc.
   This file is part of the GNUstep GUI Library, licensed under the GNU
   Lesser General Public License, version 2 or (at your option) any later version.
*/

#if defined(__APPLE__)
#include_next <QuartzCore/CAMediaTimingFunction.h>
#else
#ifndef _GNUstep_H_CAMediaTimingFunction
#define _GNUstep_H_CAMediaTimingFunction

#import <AppKit/AppKitDefines.h>
#import <Foundation/NSObject.h>

@class NSString;

typedef NSString *CAMediaTimingFunctionName;

APPKIT_EXPORT CAMediaTimingFunctionName const kCAMediaTimingFunctionLinear;
APPKIT_EXPORT CAMediaTimingFunctionName const kCAMediaTimingFunctionEaseIn;
APPKIT_EXPORT CAMediaTimingFunctionName const kCAMediaTimingFunctionEaseOut;
APPKIT_EXPORT CAMediaTimingFunctionName const kCAMediaTimingFunctionEaseInEaseOut;
APPKIT_EXPORT CAMediaTimingFunctionName const kCAMediaTimingFunctionDefault;

APPKIT_EXPORT_CLASS
@interface CAMediaTimingFunction : NSObject <NSSecureCoding>
{
@private
  float _controlPoints[4];
}

+ (instancetype) functionWithName: (CAMediaTimingFunctionName)name;
+ (instancetype) functionWithControlPoints: (float)c1x : (float)c1y
                                          : (float)c2x : (float)c2y;
- (instancetype) initWithControlPoints: (float)c1x : (float)c1y
                                      : (float)c2x : (float)c2y;
- (void) getControlPointAtIndex: (size_t)index values: (float *)values;

@end

#endif
#endif
