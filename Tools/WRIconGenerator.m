#import <Cocoa/Cocoa.h>

static NSColor *WRColor(CGFloat red, CGFloat green, CGFloat blue, CGFloat alpha) {
    return [NSColor colorWithCalibratedRed:red green:green blue:blue alpha:alpha];
}

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        if (argc != 2) {
            fprintf(stderr, "usage: WRIconGenerator output.png\n");
            return 2;
        }
        [NSApplication sharedApplication];
        const NSInteger size = 1024;
        NSBitmapImageRep *bitmap = [[NSBitmapImageRep alloc]
            initWithBitmapDataPlanes:NULL
                          pixelsWide:size
                          pixelsHigh:size
                       bitsPerSample:8
                     samplesPerPixel:4
                            hasAlpha:YES
                            isPlanar:NO
                      colorSpaceName:NSCalibratedRGBColorSpace
                        bitmapFormat:0
                         bytesPerRow:0
                        bitsPerPixel:0];
        NSGraphicsContext *context = [NSGraphicsContext graphicsContextWithBitmapImageRep:bitmap];
        [NSGraphicsContext saveGraphicsState];
        NSGraphicsContext.currentContext = context;
        context.imageInterpolation = NSImageInterpolationHigh;

        NSRect canvas = NSMakeRect(0, 0, size, size);
        [[NSColor clearColor] setFill];
        NSRectFill(canvas);
        NSRect tile = NSInsetRect(canvas, 32, 32);
        NSBezierPath *tilePath = [NSBezierPath bezierPathWithRoundedRect:tile xRadius:226 yRadius:226];
        NSGradient *background = [[NSGradient alloc] initWithStartingColor:WRColor(0.22, 0.26, 0.27, 1)
                                                                  endingColor:WRColor(0.08, 0.11, 0.12, 1)];
        [background drawInBezierPath:tilePath angle:-45];

        NSShadow *shadow = [[NSShadow alloc] init];
        shadow.shadowColor = WRColor(0, 0, 0, 0.42);
        shadow.shadowBlurRadius = 30;
        shadow.shadowOffset = NSMakeSize(0, -22);
        [NSGraphicsContext saveGraphicsState];
        [shadow set];

        NSRect body = NSMakeRect(265, 190, 494, 550);
        NSBezierPath *bodyPath = [NSBezierPath bezierPathWithRoundedRect:body xRadius:132 yRadius:132];
        [WRColor(0.14, 0.19, 0.20, 0.96) setFill];
        [bodyPath fill];
        [NSGraphicsContext restoreGraphicsState];

        [NSGraphicsContext saveGraphicsState];
        NSBezierPath *inner = [NSBezierPath bezierPathWithRoundedRect:NSInsetRect(body, 10, 10)
                                                              xRadius:122 yRadius:122];
        [inner addClip];
        NSRect waterRect = NSMakeRect(NSMinX(body), NSMinY(body), NSWidth(body), 310);
        NSGradient *water = [[NSGradient alloc] initWithStartingColor:WRColor(0.20, 0.65, 0.70, 0.96)
                                                             endingColor:WRColor(0.42, 0.91, 0.92, 0.96)];
        [water drawInRect:waterRect angle:90];
        [WRColor(0.65, 0.97, 0.96, 0.90) setFill];
        NSBezierPath *surface = [NSBezierPath bezierPathWithRoundedRect:NSMakeRect(NSMinX(body), NSMaxY(waterRect) - 8,
                                                                                   NSWidth(body), 17)
                                                                    xRadius:8 yRadius:8];
        [surface fill];

        NSGradient *glass = [[NSGradient alloc] initWithStartingColor:WRColor(0.80, 0.91, 0.92, 0.34)
                                                              endingColor:WRColor(0.30, 0.39, 0.40, 0.13)];
        [glass drawInBezierPath:inner angle:0];
        NSBezierPath *highlight = [NSBezierPath bezierPath];
        highlight.lineWidth = 22;
        highlight.lineCapStyle = NSLineCapStyleRound;
        [highlight moveToPoint:NSMakePoint(337, 253)];
        [highlight curveToPoint:NSMakePoint(341, 665)
                  controlPoint1:NSMakePoint(319, 400)
                  controlPoint2:NSMakePoint(324, 570)];
        [WRColor(1, 1, 1, 0.34) setStroke];
        [highlight stroke];
        [NSGraphicsContext restoreGraphicsState];

        [WRColor(0.90, 0.96, 0.95, 0.52) setStroke];
        bodyPath.lineWidth = 15;
        [bodyPath stroke];

        NSRect cap = NSMakeRect(241, 706, 542, 137);
        NSBezierPath *capPath = [NSBezierPath bezierPathWithRoundedRect:cap xRadius:52 yRadius:52];
        [WRColor(0.07, 0.10, 0.11, 1) setFill];
        [capPath fill];
        NSRect whiteButton = NSMakeRect(422, 744, 180, 72);
        NSBezierPath *buttonPath = [NSBezierPath bezierPathWithRoundedRect:whiteButton xRadius:26 yRadius:26];
        [WRColor(0.95, 0.94, 0.90, 1) setFill];
        [buttonPath fill];

        NSRect nozzle = NSMakeRect(447, 814, 130, 94);
        NSBezierPath *nozzlePath = [NSBezierPath bezierPathWithRoundedRect:nozzle xRadius:31 yRadius:31];
        [WRColor(0.29, 0.34, 0.35, 1) setFill];
        [nozzlePath fill];
        [WRColor(0.85, 0.91, 0.90, 0.30) setStroke];
        nozzlePath.lineWidth = 8;
        [nozzlePath stroke];

        NSBezierPath *handle = [NSBezierPath bezierPath];
        handle.lineWidth = 44;
        handle.lineCapStyle = NSLineCapStyleRound;
        [handle moveToPoint:NSMakePoint(355, 842)];
        [handle curveToPoint:NSMakePoint(669, 842)
               controlPoint1:NSMakePoint(355, 955)
               controlPoint2:NSMakePoint(669, 955)];
        [WRColor(0.07, 0.10, 0.11, 1) setStroke];
        [handle stroke];

        CGFloat markY = NSMinY(body) + NSHeight(body) * 0.85;
        NSBezierPath *mark = [NSBezierPath bezierPath];
        mark.lineWidth = 13;
        mark.lineCapStyle = NSLineCapStyleRound;
        [mark moveToPoint:NSMakePoint(635, markY)];
        [mark lineToPoint:NSMakePoint(711, markY)];
        [WRColor(0.95, 0.94, 0.90, 0.92) setStroke];
        [mark stroke];
        NSDictionary *attributes = @{
            NSFontAttributeName: [NSFont systemFontOfSize:54 weight:NSFontWeightBold],
            NSForegroundColorAttributeName: WRColor(0.95, 0.94, 0.90, 0.96),
        };
        NSString *label = @"850";
        NSSize labelSize = [label sizeWithAttributes:attributes];
        [label drawAtPoint:NSMakePoint(590 - labelSize.width, markY - labelSize.height / 2)
            withAttributes:attributes];

        [context flushGraphics];
        [NSGraphicsContext restoreGraphicsState];
        NSData *png = [bitmap representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
        NSString *outputPath = [NSString stringWithUTF8String:argv[1]];
        if (![png writeToFile:outputPath atomically:YES]) {
            fprintf(stderr, "failed to write %s\n", argv[1]);
            return 1;
        }
        return 0;
    }
}
