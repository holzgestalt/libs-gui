/* Optional platform view peers. No toolkit or theme dependency belongs here.
   Registration and callbacks are on the AppKit thread; peers are weakly held. */
#ifndef _GNUstepGUI_GSNativeView_h
#define _GNUstepGUI_GSNativeView_h
#import <AppKit/NSView.h>
/* Source-view lifecycle notification when its optional native peer changes. */
@interface NSView (GSNativeViewLifecycle)
- (void)nativeViewPeerDidChange;
@end
@protocol GSNativeViewPeer <NSObject>
- (void)invalidateNativeView:(NSView *)view inRect:(NSRect)rect;
- (BOOL)ownsLayoutForNativeView:(NSView *)view;
- (void)layoutNativeView:(NSView *)view;
- (BOOL)focusNativeView:(NSView *)view;
@optional
/* The peer animates this control without AppKit timers or worker threads. */
- (BOOL)ownsAnimationForNativeView:(NSView *)view;
/* The native container paints the standard view background. */
- (BOOL)ownsBackgroundForNativeView:(NSView *)view;
@end
/* Draw only this view, with native dirty-region queries, in the current context. */
APPKIT_EXPORT void GSDrawNativeView(NSView *view, NSRect rect);
/* True while a native peer is drawing this view for display. */
APPKIT_EXPORT BOOL GSIsDrawingNativeView(NSView *view);
@class NSSplitView;
/* Report completed native divider movement after pane frames are updated. */
APPKIT_EXPORT void GSNativeSplitViewDidResizeSubviews(NSSplitView *view);
@protocol GSNativeEventSource <NSObject>
- (NSEvent *)nativeEventMatchingMask:(NSUInteger)mask dequeue:(BOOL)dequeue;
@end
APPKIT_EXPORT id<GSNativeEventSource> GSSetNativeEventSource(id<GSNativeEventSource> source);
APPKIT_EXPORT NSEvent *GSNextNativeEvent(NSUInteger mask, BOOL dequeue);
APPKIT_EXPORT void GSSetNativeViewPeer(NSView *view, id<GSNativeViewPeer> peer);
APPKIT_EXPORT id<GSNativeViewPeer> GSNativeViewPeerForView(NSView *view);
#endif
