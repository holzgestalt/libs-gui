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
/* A native peer places an island, a view it lets AppKit draw with its
   subviews, and AppKit lays out what is inside it. The window's layout pass
   starts at the content view, whose layout the peer owns, and never reaches
   an island: the peer calls this after it has set the island's frame. Only
   the constraints between the island and its descendants are solved, with
   the island's size as given. NO if it has none: autoresizing, which AppKit
   does as the island's frame changes, has laid it out. */
APPKIT_EXPORT BOOL GSLayoutNativeIsland(NSView *view);
/* Called by the peer outside native measurement, allocation and drawing.
   The first call records the source size. Later calls reuse the measurements
   until an input changes. With placed=YES, also lay out a dirty or resized
   island at its current bounds. Returns YES if a layout pass ran. Sizes and
   the first baseline from the top are in AppKit points. A zero baseline
   means none. Any output may be NULL. */
APPKIT_EXPORT BOOL GSUpdateNativeIsland(NSView *view, BOOL placed,
                                        NSSize *minimum, NSSize *natural,
                                        CGFloat *baseline);
/* Forget what GSLayoutNativeIsland() keeps for a view that is no longer an
   island; it keeps the view until then. */
APPKIT_EXPORT void GSForgetNativeIsland(NSView *view);
/* Report completed native divider movement after pane frames are updated. */
APPKIT_EXPORT void GSNativeSplitViewDidResizeSubviews(NSSplitView *view);
@protocol GSNativeEventSource <NSObject>
- (NSEvent *)nativeEventMatchingMask:(NSUInteger)mask dequeue:(BOOL)dequeue;
@end
APPKIT_EXPORT id<GSNativeEventSource> GSSetNativeEventSource(id<GSNativeEventSource> source);
APPKIT_EXPORT NSEvent *GSNextNativeEvent(NSUInteger mask, BOOL dequeue);
/* Makes an event NSApp's current event, as -sendEvent: does for the
   events it dispatches: a native peer that sends an event to its view
   directly calls it first, so that -[NSApplication currentEvent] is the
   event the view is handling. */
APPKIT_EXPORT void GSSetCurrentEvent(NSEvent *event);
/* Changes with any change to views: their hierarchy, frames, visibility,
   and what they display. A peer that mirrors views natively can skip that
   work while the count stays the same. It only increases. */
APPKIT_EXPORT NSUInteger GSViewChangeCount(void);
APPKIT_EXPORT void GSSetNativeViewPeer(NSView *view, id<GSNativeViewPeer> peer);
APPKIT_EXPORT id<GSNativeViewPeer> GSNativeViewPeerForView(NSView *view);
#endif
