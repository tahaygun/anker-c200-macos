#!/bin/sh
case "$*" in
    'caps -d 291a:3369')
        printf '%s\n' '{"controls":[
          {"name":"saturation","min":0,"max":100,"step":1,"value":56,"writable":true},
          {"name":"horizontal_flip","min":0,"max":1,"step":1,"value":0,"writable":true},
          {"name":"zoom_absolute","min":100,"max":400,"step":1,"value":100,"writable":true},
          {"name":"pan_absolute","min":-36000,"max":36000,"step":3600,"value":0,"writable":true},
          {"name":"tilt_absolute","min":-36000,"max":36000,"step":3600,"value":3600,"writable":true},
          {"name":"contrast","min":0,"max":100,"step":1,"value":50,"writable":false},
          {"name":"sharpness","min":50,"max":50,"step":1,"value":50,"writable":true},
          {"name":"focus_absolute","min":300,"max":650,"step":1,"value":300,"writable":true}
        ]}'
        ;;
    'set horizontal_flip 1 -d 291a:3369'|'get horizontal_flip -d 291a:3369') printf '1\n' ;;
    'set pan_absolute -3600 -d 291a:3369'|'get pan_absolute -d 291a:3369') printf '%s\n' '-3600' ;;
    'set saturation 58 -d 291a:3369'|'get saturation -d 291a:3369') printf '58\n' ;;
    'set zoom_absolute 150 -d 291a:3369') printf '150\n' ;;
    'get zoom_absolute -d 291a:3369') printf '100\n' ;;
    'set brightness 60 -d 291a:3369') printf '60\n' ;;
    'get brightness -d 291a:3369') printf 'uvcctl: read failed\n' >&2; exit 4 ;;
    *) printf 'Unexpected call: %s\n' "$*" >&2; exit 2 ;;
esac
