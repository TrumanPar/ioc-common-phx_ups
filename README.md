# QUINT4 UPS Modbus TCP IOC

## Overview

This IOC reads Phoenix Contact QUINT4-UPS/24DC/24DC/10/EIP (part 2907069)
diagnostics and exposes its writable UPS settings using the EPICS Modbus module.
The screen separates requested setpoints from device readbacks.

## Register mapping and verification

Hardware probes support the manual's **PN address column**, not direct EIP
parameter numbers. The IOC now uses those addresses with function 3 and unit 1.
The user device/system names read correctly at 0x1000/0x1020 with high-byte-first
characters. Input voltage at 0x2004 returned 24510 mV. At 0x1040 the parameter
words 0x1020, 0x0190 match the documented default 0x01901020 when decoded
low-word-first; `UINT32_LE` is therefore the new 32-bit default. Other
multiword fields still need independent verification.

Battery 1 addresses use the inferred 0x42xx bank: the EC address minus 0x2000,
consistent with the explicit PN entry 0x42A8. Most battery PN entries omit
this prefix. The Battery 1 table contains read-only module data, even where
fields describe charge/discharge limits. Writable UPS configuration uses the
separate 0x10xx table; it does not write the battery-module registers.

Absorption voltage uses PN 0x104E: the printed 0x000B entry is treated as a
typo, consistent with EC 0x304E and adjacent PN entries.

In `children/ioc-tst-ups-01.cfg`, set the actual UPS `HOST` and `PORT`
(normally 502). The unit ID is fixed at 1; function 3 reads holding registers
and function 16 writes settings. Startup fixes 32-bit values to `UINT32_LE`
and strings to `STRING_HIGH_LOW`; neither is a child configuration option.
`SCAN` is an EPICS scan period. Every parameter
is read separately using absolute addressing; scan traffic is proportional to
the number of records. A communication error is reported by the affected PV.
`SERIAL:WORDS` exposes four raw 16-bit words because the serial number's
encoding has not been verified. The raw status, alarm and warning masks remain
available for diagnostics; the screen uses decoded read-only states.

### Decoded states

`upsStatus.db` decodes the manual's function/interface bits and actual alarm/
warning bits without additional Modbus reads. Its enum records follow the
existing raw PVs through `CP MS` links, inheriting communication alarms and
timestamps. Active UPS alarms have MAJOR severity; active warnings have MINOR
severity. Alarm enums use `OK` / `ERROR`; warning enums use `OK` / `WARNING`.
Reserved bits are not presented as named conditions.
Signed helper calculations preserve every bit of unsigned 32-bit words when
passing them to EPICS Raw Soft Channel enum support.

Battery communication distinguishes inactive, addressing and normal
communication. The mode-selector PV exposes the documented timer/PC-mode choices;
undocumented codes remain invalid rather than being assigned a meaning.
The battery fuse is an enum: **65535 means Fuse OK**, and **23861 means Fuse
broken** (MAJOR alarm), per manual section 16.21. Other codes are invalid.
Its original register value is available as `BAT:MODULE:FUSE_RAW`.

The live screen labels the configured I/O assignments as Alarm (DO1),
On Battery (DO2), Ready (DO3), and Remote (DI1). These are the
assigned signal names, not an automatic decode of the programmable I/O codes;
if the assignments or polarity change, update the labels/enum interpretation.
Pin identities remain in the tooltips and existing PV names.
DI1-DI3 and DO1-DO3 use `False` / `True` for bit values 0 / 1.
The Alarm output (DO1) retains MAJOR severity when True; separate alarm/warning
records retain their `OK` / `ERROR` / `WARNING` text.
DI3 (battery start) is hidden, along with the redundant function-mask Remote
and autonomic-start input indicators. All those PVs and archive entries remain.

The other live-screen omissions are UPS firmware, mode-selector status/use,
additional-charger status, battery-capacity-test status, SOC initialization,
new-log-data status, both service-button indicators, and delay 2/3 running
flags. UPS boost, power-supply boost, and the unused Boost input (DI2) are
also hidden. Their PVs and archive entries are retained too.
Digital I/O and indicators is the first group on Live diagnostics. The entire
Operating controls and timers group is hidden, including startup, Remote-use,
service-mode, delay 1 and system-test indicators. Their PVs remain available.
Existing writable configuration and separate alarm/warning conditions are
unchanged. Removing a widget is not an EPICS access restriction; the decoded
status PVs themselves are read-only.

Alarm-sensitive readback labels retain the standard EPICS severity colors as
backgrounds with black text: yellow for MINOR, red for MAJOR, magenta for
INVALID, and white with a dashed dark border for disconnected channels.
This avoids low-contrast yellow warning text on the light screen background.
Normal labels retain their default appearance; physical LED graphics are
independent of this label styling.

The retained operating-control PVs distinguish state from enable:
- `Starting up = False` means the UPS startup bit is not set, not a startup fault.
  Startup, new-log-data and ready-to-buffer flags use `False` / `True`.
- Remote input state is separate from the `Remote-use flag` (function-status
  bit 10). The manual describes this as Remote enabled/disabled without defining
  polarity, so its enum reports `Unset` / `Set`, not `Disabled` / `Enabled`.
  This flag alone is not a verified indication that the Remote input will work.
- The retained service-button enable PV reports whether button use is allowed;
  its separate input-state PV reports whether it is pressed. Neither is shown.
  The parameter mask has a configurable service-button enable/disable bit
  (bit 20), distinct from service-mode selection (bit 19). The supplied table
  does not say button enable is conditional on a battery-replacement alarm.
- All three delay running flags are hidden. Their status PVs and
  `CONFIG:SHUTDOWN_DELAY1/2/3` settings remain available; the register table
  identifies delay 1 with PC shutdown but does not specify the downstream
  actions of delays 2/3. All three status PVs use `Idle` / `Running`.
- The mode selector chooses battery-buffer timing (including custom timing)
  or PC mode; it is not the current mains/battery operating state.

The front-panel status LED is one `PyDMDrawingCircle` driven by interface bits
12-14: green, yellow or red, with gray for off. Simultaneous color bits are
shown as magenta rather than choosing an undocumented priority. Invalid input
is also magenta; disconnection uses the standard white/dashed alarm indication.
The five green bargraph bits (16-20) are displayed as five rectangular segments
inside a battery outline, with level 1 at the bottom. The separate red bar bit
(15) has a red rectangular indicator. These graphics display sampled physical
LED states, not a reconstruction from SOC, and cannot reproduce flashing
faster than the IOC scan period. Existing LED PVs and archive entries are unchanged.

### UPS versus battery-module measurements

Live diagnostics shows UPS battery status. Nominal capacity and resistance
appear together under UPS settings / Battery module parameters; they are not current
measurements. The IOC has no measured resistance or Ah-capacity PV. SOC and SOH
are percentages, while usable capacity is a configuration setting.
The screen omits the separate
module SOC, SOH and temperature readouts to avoid duplicate-looking values;
their PVs and archive entries remain available.

| Quantity | Live UPS status address | Battery 1 address |
|---|---|---|
| SOC | 0x200F | 0x4287 (inferred) |
| SOH | 0x2013 | 0x4288 (inferred) |
| Battery temperature | 0x200D | 0x42A3 (inferred) |
| Battery/internal voltage | 0x200A | 0x42A7 (inferred) |

Both SOC/SOH pairs are direct UINT16 percentage reads; there is no scaling that
would convert 100% into 0%. The reported module zeros are not yet explained:
the inferred address mapping and support for these fields require independent
verification. A successful read alone does not establish their meaning.

The module internal-voltage measurement is separate from the UPS battery-voltage
measurement; the supplied table does not document their measurement points.
Module block voltage is read independently at the explicit PN address 0x42A8.
The IOC converts both module voltages from mV to V; it does not divide internal
voltage by two. A roughly 2:1 ratio is consistent with two series 12 V blocks in
a 24 V pack, but the table does not identify which block (or an average) is
reported.

The low-current discharge-end voltage returned 65535. The manual lists a
0-65535 mV range and battery-dependent defaults (for example 21000 mV), but no
special explanation for 65535. That field has been removed, not treated as a
real 65.535 V battery limit.

### Engineering units

Measurements use V, A, degC, Ah, Ohm and V/K. Each converted PV has a
device-native `_RAW` companion: for example, `VIN_RAW = 24510 mV` produces
`VIN = 24.510 V`. The same convention applies to
battery parameters. Temperatures use `degC = K - 273.15`; capacity uses
`Ah = raw / 10`. Seconds, months and percentages are unchanged.

The raw record performs the Modbus read and forward-links to a passive
calculation; scaling adds no hardware requests. Calculated values inherit
the raw record's timestamp and alarm severity. All numeric records that support engineering units have EGU,
including descriptive `code`, `bitmask`, `count` or `word` for dimensionless
values. String records do not support EGU. Existing firmware/serial encodings,
unsigned register decoding and unverified mappings are unchanged.

Existing converted PV names carry engineering units, not native units.
Historical native-unit samples under those names are not converted retroactively.

## Writable UPS configuration

`app/Db/upsSettings.substitutions` defines 39 writable settings: the two user
names and 37 numeric settings. The EPICS build expands `upsSetting.template`
and `upsName.template` into `db/upsSettings.db`.

Each setpoint has an independently polled `_RBV` counterpart. Numeric settings
also expose `_RBV_RAW` in device units. For example:

| Setpoint | Device readback | Units |
|---|---|---|
| `CHARGE_CURRENT:SET` | `CHARGE_CURRENT:SET_RBV` | A |
| `CONFIG:ABSORPTION_VOLTAGE` | `CONFIG:ABSORPTION_VOLTAGE_RBV` | V |
| `CONFIG:BUFFER_TIME` | `CONFIG:BUFFER_TIME_RBV` | s |
| `DEVICE_NAME` | `DEVICE_NAME_RBV` | text |

`DEVICE_NAME` and `SYSTEM_NAME` are now output PVs; consumers that need actual
device values must use their `_RBV` counterparts.

The supported configuration covers charging/discharging, input switching
thresholds, buffering/shutdown timing, alarm/warning thresholds,
operating mode, digital-I/O codes and parameter bitmasks.
The UPS settings tab combines writable controller settings and alarm/warning
settings with the read-only Battery 1 parameters. Each writable row shows the
setpoint on the left and independent device readback on the right. The module charge/discharge limits and nominal values are documented as
read-only; similarly named controller settings are separate registers, not
write controls for those module values. The module temperature-limit records
have been removed.

The IOC-only battery and UPS temperature alarms use `BAT:TEMP_RAW` and
`TEMP_RAW`, respectively, converting their kelvin readings to degrees Celsius
for comparison with writable `BAT:TEMP:LOW` / `BAT:TEMP:HIGH` and
`TEMP:LOW` / `TEMP:HIGH` limits in degC. These limits are local soft records,
not UPS settings; they are saved in the standard `autoSettings` set.
Each pair must be set, finite, and low must be strictly below high. The alarm
is MAJOR when temperature is below low or above high, and INVALID for missing
or invalid limits or a bad temperature. Boundaries are inclusive (equal to a
limit is OK). `BAT:TEMP:ALARM` and `TEMP:ALARM` are 0 for OK, 1 for out of
range, and 2 for invalid inputs; their severities can also indicate read errors.
`BAT:TEMP:ALARM:STATE` remains available as an enum. The temperature records
`BAT:TEMP` and `TEMP` inherit severity from both the raw reading and their
corresponding alarm using `MS` links; the screen reads them directly. Red means
MAJOR, magenta INVALID. The alarms read the raw measurements rather than the
temperature records to avoid a circular severity dependency.
On first startup without saved values, each alarm is INVALID until both limits
are supplied. These limits do not change UPS alarms or PLC logic.
The conductance-test interval, user-installed battery capacity, battery internal
resistance maximum, UPS-to-battery cable resistance and controller charge
temperature coefficient are omitted. The logged
measurements and user counters that returned all-ones values have been removed
from the database, screen and archive; they are not replaced with zeros.

Numeric output limits use the manual's ranges for the 10 A model. In particular,
charge current is 0.2-3 A.
An input guard blocks out-of-range requests before EPICS drive-limit conversion.
Single-word outputs
use `asynInt32` with `LINR=SLOPE` so scaled values round to the nearest device
integer. Double-word codes use `asynFloat64` to preserve the full unsigned
32-bit range; enter integer decimal codes/bitmasks. Function-enable and other
bitmask fields expose raw register values, not decoded choices. The screen
provides read-only device readbacks for the parameter, DO1/DO2/DO3 and
function-enable masks; their existing output PVs remain available to expert
clients. This is a screen restriction, not EPICS access security.
A temperature difference remains in K.

Some manual defaults say "disabled" rather than specifying a numeric encoding.
No new disable encoding is inferred, and all-ones values are not filtered
globally: some configuration registers legitimately use them as defaults.
Names accept up to 31 characters plus a terminating zero in the 32-byte field.

On the configuration tabs, the left field is the setpoint and the right field
is the device readback. Press Enter in a setpoint field to submit a write.
Changing I/O, mode, charging or shutdown settings can affect UPS operation;
the manual's allowed range is not a recommendation for the installed battery.

All 39 outputs use `PINI=YES`. Asyn first reads the current hardware settings,
including the two names. Dedicated relative-addressed string write ports provide
the initial name reads; ordinary name readbacks still poll independently.
Autosave then restores `upsSettings.sav` in pass 1, after device initialization
and before PINI processing. Startup deliberately writes the restored settings
to the UPS. No custom C initialization/alarm hook is used.

The normal autosave mechanism generates `upsSettings.req` from `upsAutosaveFields`
info nodes and monitors it with a five-second save delay. It saves each output's
`VAL` and `UDF`, not the measured `_RBV` values. Saving `UDF` preserves the
undefined state of an output that could not be initialized, rather than turning
an uninitialized zero or blank into an authoritative setting on the next boot.
The existing IOC-administration save sets are unchanged.

On the first boot, when there is no UPS save file, successfully read hardware
settings initialize the outputs and are processed, then captured by autosave.
Check the setpoints, `_RBV`s and autosave status before relying on that first
save. A missing entry in a later save falls back to device initialization;
restore is not an all-or-nothing transaction.

Undefined outputs are disabled with INVALID severity and do not write.
Numeric outputs additionally check their value against the configured limits
before processing: NaN and out-of-range values, including all-ones values
outside the range, stay disabled instead of being clamped and written back.
This guard applies to operator writes too: enter an in-range value to enable
processing. A Channel Access write to `VAL` defines the record; no manual
change to `UDF` is needed. A defined, intentionally empty name remains allowed.
Readbacks continue polling even when an output is disabled.
Check the output alarm and `_RBV` after each write: an accepted Modbus request
is not a substitute for observing the device setting.

On subsequent IOC boots the saved configuration is authoritative, so it
overwrites settings changed outside the IOC. An unavailable UPS causes read/
write errors; a restored setpoint alone does not demonstrate a successful write.
This does not establish whether the UPS retains each setting across its own
power cycle. A reset-to-defaults button
is deferred because some manual defaults are described only as "disabled"
without their numeric encodings.

The EDS identifies 0x30 as status functions, while the manual's status table
labels it battery firmware. The EDS lists 0x40 as four bytes, but the manual
lists two. Both interpretations need device verification.

Live checks confirmed the device name, a plausible scaled input voltage
(24.52 V) with no EPICS alarm, and a 100% state-of-charge readback. This does
not verify every register or the battery bank.

## Measurement history

`app/Db/ups.archive` lists the UPS PVs, including decoded states, configuration setpoints,
readbacks and native-unit companions, using the PCDS `30 monitor`
archive convention. The child IOC expands this list for each device alongside
the existing IOC administration archive list.
Internal `:WRITE_OK` processing guards are not archived.
Rebuild to regenerate `children/build/archive/ioc-tst-ups-01.archive`,
then submit the list through the site's IOC Manager/archiver workflow and
confirm ingestion. Creating the file alone does not start recording history.

UPS readbacks are not restored by autosave. The autosave connection count
therefore remains a count of saved settings, not UPS measurements or device
communication health.

## PyDM screen

The `screens/ups.ui` screen shows live measurements, decoded operating states
and counters together, combined UPS settings and read-only module parameters,
alarm/warning states, and expert/I/O configuration. The serial number's
unverified raw word array is not displayed. Launch it for a device with:

```bash
pydm -m "BASE=TST:UPS:01" screens/ups.ui
```

The child IOC's generated PyDM launcher opens one screen per configured
device. Existing measurement channels show the IOC's engineering units;
the screen applies no additional scaling.
Decoded alarm and warning states carry EPICS severity, while other readbacks
continue to show their own EPICS communication/record alarms.

The layout follows the ECS UI/UX screen guidelines: an 850 x 730 initial
window, 11-point Sans Serif readbacks, a 12-point bold pale-blue header, framed
sections, and vertically scrolling tabs without horizontal scrollbars. Device
names are bold; units continue to come from the PVs. No custom widgets or
additional runtime dependencies are required.

Before deployment, check the screen on a hutch workstation at 100% zoom and
increase the PyDM font size twice to confirm text remains unclipped. Also check
disconnected/alarmed readbacks and the decoded UPS states.

When editing the UI XML, keep `stdset="0"` on PyDM-specific properties such as
`channel`, `showUnits` and `alarmSensitiveContent`. The compiled PyDM loader
must use Qt property assignment rather than nonexistent `set...` methods.

## Build and deployment

### Building

After relocating the repository, clean and rebuild before using generated IOC
files; they can contain absolute paths to the previous location.
After source updates, rebuild before restarting. The database is installed as
`db/ups.db`; pre-cleanup generated files may still refer to `db/upsTest.db`.

All compilation and macro expansion uses `make`:

```bash
# Build both parent and child IOCs (from repo root)
make

# Delete all build files
make clean

# Clean and build in one step
make rebuild
```

### Running
The build creates a launch script for each child in:
> /children/build/iocBoot/[ioc_name]/st.cmd

You can run this script directly to start the IOC, but using [IOC Manager](https://confluence.slac.stanford.edu/spaces/PCDS/pages/177176665/IOC+Manager+Staff+Guide) is preferred for ioc process management. Ioc manager will also handle [adding the archive files to the archiver for you](https://confluence.slac.stanford.edu/spaces/timing/pages/433984366/Using+the+Archiver+Scripts+and+Checking+PV+Status).

### Deployment

- Use the `ioc-deploy` script for deployment.
