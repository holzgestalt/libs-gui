/*
   CIFilter.h

   A stand-in for Core Image's CIFilter.

   Copyright (C) 2026 Free Software Foundation, Inc.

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

#if defined(__APPLE__)
#include_next <CoreImage/CIFilter.h>
#else

#ifndef _GNUstep_H_CIFILTER
#define _GNUstep_H_CIFILTER

#import <Foundation/Foundation.h>
#import <CoreImage/CIImage.h>
#import <CoreImage/CIColor.h>
#import <CoreImage/CIVector.h>

/* The keys of a filter's parameters. */
APPKIT_EXPORT NSString * const kCIInputImageKey;
APPKIT_EXPORT NSString * const kCIOutputImageKey;
APPKIT_EXPORT NSString * const kCIInputBackgroundImageKey;
APPKIT_EXPORT NSString * const kCIInputTimeKey;
APPKIT_EXPORT NSString * const kCIInputTransformKey;
APPKIT_EXPORT NSString * const kCIInputScaleKey;
APPKIT_EXPORT NSString * const kCIInputAspectRatioKey;
APPKIT_EXPORT NSString * const kCIInputCenterKey;
APPKIT_EXPORT NSString * const kCIInputRadiusKey;
APPKIT_EXPORT NSString * const kCIInputAngleKey;
APPKIT_EXPORT NSString * const kCIInputRefractionKey;
APPKIT_EXPORT NSString * const kCIInputWidthKey;
APPKIT_EXPORT NSString * const kCIInputSharpnessKey;
APPKIT_EXPORT NSString * const kCIInputIntensityKey;
APPKIT_EXPORT NSString * const kCIInputEVKey;
APPKIT_EXPORT NSString * const kCIInputSaturationKey;
APPKIT_EXPORT NSString * const kCIInputColorKey;
APPKIT_EXPORT NSString * const kCIInputBrightnessKey;
APPKIT_EXPORT NSString * const kCIInputContrastKey;
APPKIT_EXPORT NSString * const kCIInputBiasKey;
APPKIT_EXPORT NSString * const kCIInputWeightsKey;
APPKIT_EXPORT NSString * const kCIInputGradientImageKey;
APPKIT_EXPORT NSString * const kCIInputMaskImageKey;
APPKIT_EXPORT NSString * const kCIInputTargetImageKey;
APPKIT_EXPORT NSString * const kCIInputExtentKey;
APPKIT_EXPORT NSString * const kCIInputVersionKey;

/* The keys of a filter's attributes. */
APPKIT_EXPORT NSString * const kCIAttributeFilterName;
APPKIT_EXPORT NSString * const kCIAttributeFilterDisplayName;
APPKIT_EXPORT NSString * const kCIAttributeFilterCategories;

/* Filter categories. */
APPKIT_EXPORT NSString * const kCICategoryBlur;
APPKIT_EXPORT NSString * const kCICategoryColorAdjustment;
APPKIT_EXPORT NSString * const kCICategoryColorEffect;
APPKIT_EXPORT NSString * const kCICategoryCompositeOperation;
APPKIT_EXPORT NSString * const kCICategoryDistortionEffect;
APPKIT_EXPORT NSString * const kCICategoryGenerator;
APPKIT_EXPORT NSString * const kCICategoryGeometryAdjustment;
APPKIT_EXPORT NSString * const kCICategoryStylize;
APPKIT_EXPORT NSString * const kCICategoryTransition;
APPKIT_EXPORT NSString * const kCICategoryBuiltIn;

/**
 * <p>A filter that keeps its name and parameters, set with
 * <code>-setValue:forKey:</code> as in Core Image.  GNUstep has no filters,
 * so the output image is the input image unchanged, and nil for a filter
 * without one (a generator).  Code that adds a blur or a color change still
 * shows the image, without the effect.</p>
 */
APPKIT_EXPORT_CLASS
@interface CIFilter : NSObject <NSCopying, NSCoding>
{
  @private
  NSString *_name;
  NSMutableDictionary *_parameters;
  BOOL _enabled;
}

/** Returns a filter with the name.  Any name is taken, since none is known
 * here.
 */
+ (CIFilter *) filterWithName: (NSString *)name;
+ (CIFilter *) filterWithName: (NSString *)name
          withInputParameters: (NSDictionary *)params;
+ (CIFilter *) filterWithName: (NSString *)name
                         keysAndValues: (id)key0, ...;
/** Returns an empty array: there are no filters here. */
+ (NSArray *) filterNamesInCategory: (NSString *)category;
+ (NSArray *) filterNamesInCategories: (NSArray *)categories;

@property (copy) NSString *name;
@property (getter=isEnabled) BOOL enabled;
/** The keys of the parameters set so far. */
@property (readonly) NSArray *inputKeys;
/** kCIOutputImageKey. */
@property (readonly) NSArray *outputKeys;
/** The filter's name, under kCIAttributeFilterName and
 * kCIAttributeFilterDisplayName.
 */
@property (readonly) NSDictionary *attributes;
/** The input image unchanged; see the class description. */
@property (readonly) CIImage *outputImage;

/** Does nothing: no default values are known here. */
- (void) setDefaults;

@end

#endif /* _GNUstep_H_CIFILTER */
#endif /* __APPLE__ */
