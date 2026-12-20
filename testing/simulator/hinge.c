// Folds, unfolds and turns the iPhone Duo simulator, so that the UI tests can use the app in each pose.
//
// simctl has no command for the hinge. Xcode's Device Hub moves it by posting a vendor-defined HID event
// inside the simulator, and this posts the same event. It is compiled for the simulator and run in it:
//
//   xcrun simctl spawn <udid> <this program> angle <from> <to>    0 is closed, 180 is open flat
//   xcrun simctl spawn <udid> <this program> orient <portrait|landscape-left|landscape-right>
//
// The event is private and undocumented, so an Xcode update can break it. Only the UI tests use it, through
// pose.py; no part of it is in the app.
//
// From Foldfinch, https://github.com/Wolfsblvt/foldfinch (products/ios/ci/hinge.c).
// Adapted from hinge by Artem Novichkov, https://github.com/artemnovichkov/hinge, under its licence:
//
//   MIT License
//
//   Copyright (c) 2026 Artem Novichkov
//
//   Permission is hereby granted, free of charge, to any person obtaining a copy of this software and
//   associated documentation files (the "Software"), to deal in the Software without restriction, including
//   without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
//   copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the
//   following conditions:
//
//   The above copyright notice and this permission notice shall be included in all copies or substantial
//   portions of the Software.
//
//   THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT
//   LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN
//   NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY,
//   WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE
//   SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

#include <CoreFoundation/CoreFoundation.h>
#include <mach/mach_time.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

typedef struct __IOHIDEvent *IOHIDEventRef;
typedef struct __IOHIDEventSystemClient *IOHIDEventSystemClientRef;

extern IOHIDEventRef IOHIDEventCreateVendorDefinedEvent(CFAllocatorRef allocator, uint64_t timeStamp,
    uint32_t usagePage, uint32_t usage, uint32_t version, const uint8_t *data, CFIndex length, uint32_t options);
extern IOHIDEventSystemClientRef IOHIDEventSystemClientCreateWithType(CFAllocatorRef allocator, int type,
    CFDictionaryRef properties);
extern void IOHIDEventSystemClientDispatchEvent(IOHIDEventSystemClientRef client, IOHIDEventRef event);
extern CFDataRef IOCFSerialize(CFTypeRef object, CFOptionFlags options);

enum {
    kUsagePage = 0xFF61,
    kUsage = 0x5B,
    kClientTypeSimple = 4,
    kSerializeBinary = 1,
    // A jump straight from closed to open can leave the simulator stuck, so the hinge is swept.
    kSweepSteps = 36,
    kSweepStepMicros = 16000,
    // Time for the last event to leave before the process exits.
    kSettleMicros = 20000,
};

static void send_payload(IOHIDEventSystemClientRef client, CFStringRef source, CFStringRef type, CFTypeRef value) {
    const void *keys[] = {CFSTR("provider"), CFSTR("source"), CFSTR("type"), CFSTR("value")};
    // The name Device Hub sends. The simulator does not check it.
    const void *values[] = {CFSTR("com.apple.Virtualization.VirtualMachines"), source, type, value};
    CFDictionaryRef payload = CFDictionaryCreate(NULL, keys, values, 4,
        &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    CFDataRef data = IOCFSerialize(payload, kSerializeBinary);
    if (data) {
        IOHIDEventRef event = IOHIDEventCreateVendorDefinedEvent(NULL, mach_absolute_time(), kUsagePage, kUsage, 0,
            CFDataGetBytePtr(data), CFDataGetLength(data), 0);
        if (event) {
            IOHIDEventSystemClientDispatchEvent(client, event);
            CFRelease(event);
        }
        CFRelease(data);
    }
    CFRelease(payload);
}

static void send_angle(IOHIDEventSystemClientRef client, double degrees) {
    if (degrees < 0) degrees = 0;
    if (degrees > 180) degrees = 180;
    CFNumberRef value = CFNumberCreate(NULL, kCFNumberDoubleType, &degrees);
    send_payload(client, CFSTR("hinge-slider-control"), CFSTR("range"), value);
    CFRelease(value);
}

int main(int argc, char **argv) {
    IOHIDEventSystemClientRef client = IOHIDEventSystemClientCreateWithType(NULL, kClientTypeSimple, NULL);
    if (!client) {
        fprintf(stderr, "hinge: no HID event system client\n");
        return 1;
    }
    if (argc == 4 && strcmp(argv[1], "angle") == 0) {
        double from = atof(argv[2]), to = atof(argv[3]);
        for (int step = 0; step <= kSweepSteps; step++) {
            send_angle(client, from + (to - from) * step / kSweepSteps);
            usleep(kSweepStepMicros);
        }
    } else if (argc == 3 && strcmp(argv[1], "orient") == 0) {
        CFStringRef value = CFStringCreateWithCString(NULL, argv[2], kCFStringEncodingUTF8);
        send_payload(client, CFSTR("orientation-picker-control"), CFSTR("enum"), value);
        CFRelease(value);
    } else {
        fprintf(stderr, "usage: hinge angle <from> <to> | hinge orient <orientation>\n");
        return 64;
    }
    usleep(kSettleMicros);
    return 0;
}
