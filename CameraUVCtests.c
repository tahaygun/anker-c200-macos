#include <assert.h>
#define main uvcctl_main
#include "uvcctl.c"
#undef main

static uint8_t mirror_value;
static uint8_t pan_tilt[8] = {0, 0, 0, 0, 0x10, 0x0e, 0, 0};
static int fail_pan_read;

static IOReturn fake_request(void *self, IOUSBDevRequestTO *request)
{
    uint8_t *bytes = request->pData;
    request->wLenDone = request->wLength;
    if (request->wIndex == 0x0600 && request->wValue == 0x1100) {
        if (request->bRequest == UVC_GET_LEN) {
            assert(request->wLength == 2);
            bytes[0] = 60;
            return kIOReturnSuccess;
        }
        assert(request->wLength == 60);
        if (request->bRequest == UVC_GET_CUR) {
            bytes[0] = mirror_value;
        } else {
            assert(request->bRequest == UVC_SET_CUR && bytes[0] <= 1);
            for (int i = 1; i < 60; i++) assert(bytes[i] == 0);
            mirror_value = bytes[0];
        }
    } else {
        assert(request->wIndex == 0x0100 && request->wValue == 0x0d00);
        assert(request->wLength == sizeof(pan_tilt));
        if (request->bRequest == UVC_GET_CUR) {
            if (fail_pan_read) return kIOReturnError;
            memcpy(bytes, pan_tilt, sizeof(pan_tilt));
        } else {
            assert(request->bRequest == UVC_SET_CUR);
            memcpy(pan_tilt, bytes, sizeof(pan_tilt));
        }
    }
    return kIOReturnSuccess;
}

int main(void)
{
    IOUSBDeviceInterface500 ops = {.DeviceRequestTO = fake_request};
    IOUSBDeviceInterface500 *device = &ops;
    cam_t camera = {.dev = &device, .c200_xu_id = 6, .ct_id = 1};
    long value = 0;
    const ctrl_t *mirror = lookup("horizontal_flip");
    const ctrl_t *pan = lookup("pan_absolute");
    const ctrl_t *tilt = lookup("tilt_absolute");

    assert(write_val(&camera, mirror, 1));
    assert(read_val(&camera, mirror, UVC_GET_CUR, &value) && value == 1);
    assert(write_val(&camera, mirror, 0));
    assert(read_val(&camera, mirror, UVC_GET_CUR, &value) && value == 0);
    assert(write_val(&camera, pan, -3600));
    assert(read_val(&camera, pan, UVC_GET_CUR, &value) && value == -3600);
    assert(read_val(&camera, tilt, UVC_GET_CUR, &value) && value == 3600);
    assert(write_val(&camera, tilt, 7200));
    assert(read_val(&camera, pan, UVC_GET_CUR, &value) && value == -3600);
    fail_pan_read = 1;
    assert(!write_val(&camera, pan, 0));
    assert(decode(pan_tilt, 4, 1) == -3600);
    puts("UVC packet tests passed");
    return 0;
}
