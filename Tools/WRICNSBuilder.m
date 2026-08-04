#import <Foundation/Foundation.h>
#import <libkern/OSByteOrder.h>

static void WRAppendUInt32(NSMutableData *data, uint32_t value) {
    uint32_t bigEndian = OSSwapHostToBigInt32(value);
    [data appendBytes:&bigEndian length:sizeof(bigEndian)];
}

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        if (argc != 3) {
            fprintf(stderr, "usage: WRICNSBuilder iconset-directory output.icns\n");
            return 2;
        }
        NSString *iconset = [NSString stringWithUTF8String:argv[1]];
        NSString *output = [NSString stringWithUTF8String:argv[2]];
        NSArray<NSArray<NSString *> *> *elements = @[
            @[@"icp4", @"icon_16x16.png"],
            @[@"ic11", @"icon_16x16@2x.png"],
            @[@"icp5", @"icon_32x32.png"],
            @[@"ic12", @"icon_32x32@2x.png"],
            @[@"icp6", @"icon_32x32@2x.png"],
            @[@"ic07", @"icon_128x128.png"],
            @[@"ic13", @"icon_128x128@2x.png"],
            @[@"ic08", @"icon_256x256.png"],
            @[@"ic14", @"icon_256x256@2x.png"],
            @[@"ic09", @"icon_512x512.png"],
            @[@"ic10", @"icon_512x512@2x.png"],
        ];

        NSMutableData *payload = [NSMutableData data];
        for (NSArray<NSString *> *element in elements) {
            NSData *png = [NSData dataWithContentsOfFile:[iconset stringByAppendingPathComponent:element[1]]];
            NSData *type = [element[0] dataUsingEncoding:NSASCIIStringEncoding];
            if (png.length == 0 || type.length != 4) {
                fprintf(stderr, "invalid ICNS element: %s\n", element[1].UTF8String);
                return 1;
            }
            [payload appendData:type];
            WRAppendUInt32(payload, (uint32_t)(png.length + 8));
            [payload appendData:png];
        }

        NSMutableData *icns = [NSMutableData data];
        [icns appendData:[@"icns" dataUsingEncoding:NSASCIIStringEncoding]];
        WRAppendUInt32(icns, (uint32_t)(payload.length + 8));
        [icns appendData:payload];
        if (![icns writeToFile:output atomically:YES]) {
            fprintf(stderr, "failed to write ICNS: %s\n", output.UTF8String);
            return 1;
        }
        printf("ICNS built with %lu PNG representations\n", (unsigned long)elements.count);
        return 0;
    }
}
