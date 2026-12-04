# QUINT4 UPS IOC

EPICS Modbus TCP IOC for the Phoenix Contact QUINT4-UPS/24DC/24DC/10/EIP
(2907069).

## Configuration and operation

Configure `BASE`, `HOST`, `PORT` (normally 502), and `SCAN` in a child
configuration, for example [ioc-tst-ups-01.cfg](children/ioc-tst-ups-01.cfg).
The IOC uses Modbus unit 1, function 3 for reads and function 16 for writes.
Rebuild after IOC database or startup changes.

Registers were determined from the manual, which can be found on Phoenix Contact's
website. This IOC was tested for the 'EIP' UPS version which supports Ethernet/IP.
While intended for communication to an industrial PLC, this unit supports modbus/TCP
and thus can be easily polled via an IOC.

The screen has Diagnostics, UPS settings, and Alarms and warnings tabs.

### Startup and autosave

**IOC startup writes settings to the UPS.** Device initialization first reads
settings; autosave then restores `upsSettings.sav` before the output records
process. Saved setpoints therefore overwrite changes made outside the IOC.

On first startup without a save file, successfully read device values are
processed and saved. A missing saved entry falls back to device initialization;
restoration is not transactional. Undefined outputs are not written; EPICS
clamps out-of-range setpoints to their drive limits before writing. Check
setpoints, `_RBV` values, and autosave status before relying on a first save
or restored configuration.

Device and system names are read-only. An older `upsSettings.sav` may still
contain the removed name setpoints, causing missing-PV messages on restore;
verify autosave status and the remaining settings after the first restart.

### IOC temperature alarms

These are local EPICS alarms, separate from UPS controller alarms and PLC
logic. Their limits are autosaved and do not write to the UPS.

| Measurement | Low limit | High limit | Alarm PV |
|---|---|---|---|
| Battery | `BAT:TEMP:LOW` | `BAT:TEMP:HIGH` | `BAT:TEMP:ALARM` |
| UPS | `TEMP:LOW` | `TEMP:HIGH` | `TEMP:ALARM` |

Each limit is clamped to 10–50 °C when processed, including at startup after
autosave restore. Limits start undefined without saved values. Set low strictly
below high. The alarm is MAJOR when temperature is outside the limits; equality
is OK. Missing, non-finite, equal, or inverted limits produce INVALID, but are
not rejected. The temperature PV inherits alarm severity, so its screen reading
changes color.

### Readbacks and status

Measurements and setting readbacks use engineering units. For 16-bit numeric
readbacks, the record's `.RVAL` field contains the raw register value. The
separate `_RBV_RAW` and most measurement `_RAW` PVs have been removed.
Battery module parameters are read-only and are not controller setpoint
readbacks.
32-bit values use low-word-first (`UINT32_LE`); 32-bit writes have not been
independently verified.
The UPS's actual battery-mode time counter is available under Counters; its
reset behavior has not been verified.

The digital I/O labels reflect configured assignments: DO1 Alarm, DO2 On
Battery, DO3 Ready, and DI1 Remote. They are not automatically decoded from
the programmable I/O configuration; update the labels if assignments or
polarity change. `STATUS:INTERFACE` is the underlying I/O and indicator
bitmask, not network status. The screen's battery bargraph displays sampled
LED bits, not a calculated SOC gauge.

Red indicates MAJOR, yellow MINOR, magenta INVALID, and white with a dashed
border indicates disconnection. The Alarms and warnings tab lists individual
conditions behind the collective warning and alarm indicators.

## Verification

Battery 1 addresses are mostly inferred and need independent verification;
module SOC/SOH values have reported zero despite 100% UPS readbacks. Startup
autosave/writes and IOC temperature-alarm behavior also require runtime
verification before operational use.
