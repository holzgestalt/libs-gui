/* Private vector representation for GNUstep system symbols.
   This file is part of the GNUstep GUI Library and is distributed under
   the GNU Lesser General Public License, version 2 or later. */

#import <AppKit/NSImage.h>
#import <AppKit/NSImageRep.h>

@interface GSImageSymbolRep : NSImageRep
{
@private
  NSString *_symbolName;
  NSImageSymbolConfiguration *_configuration;
  NSInteger _shape;
}

- (instancetype) initWithSymbolName: (NSString *)name
                      configuration: (NSImageSymbolConfiguration *)configuration;
- (NSString *) symbolName;
- (NSImageSymbolConfiguration *) symbolConfiguration;

@end

@interface NSImageSymbolConfiguration (GSImageSymbolRendering)
- (CGFloat) _symbolSize;
- (CGFloat) _symbolStrokeWidth;
@end
