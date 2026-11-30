# QUINT4 UPS Modbus TCP test IOC

## UPS Modbus TCP test

This experimental IOC reads the requested QUINT4-UPS/24DC/24DC/10/EIP
parameters using the installed EPICS Modbus module. It provides only input
records and configures no Modbus write functions. It does not use a
StreamDevice `.proto` file.

The vendor has indicated that the manual's EIP addresses also apply to
Modbus TCP. `FUNCTION=3`, `UNIT=1`, zero-based addresses, two-word unsigned
big-endian values, and high-byte-first strings are **unverified assumptions**.
The manual numbers adjacent parameters even when they are wider than one
Modbus register, so conventional multi-register reads might not work.
Confirm function, address convention, widths, string format and word order
with Phoenix Contact and the actual device. Do not rely on these PVs for
protection or control.

In `children/ioc-tst-gsd-01.cfg`, set the actual UPS `HOST`, `PORT` (normally
502), and verified `UNIT` and read `FUNCTION` (3 or 4). `U32` selects the
Modbus driver's 32-bit type, such as `UINT32_BE` or `UINT32_LE`; `STRING`
selects its string format; `SCAN` is an EPICS scan period. Every parameter
is read separately using absolute addressing; scan traffic is proportional to
the number of records. A communication error is reported by the affected PV.
`SERIAL:WORDS` exposes four raw 16-bit words because the serial number's
encoding has not been verified. Measurement values use the manual's units
(mV, mA and K). Alarm and warning values are raw bit fields.

The EDS identifies 0x30 as status functions, while the manual's status table
labels it battery firmware. The EDS lists 0x40 as four bytes, but the manual
lists two. Both interpretations need device verification.

This remains a test IOC based on the `gsd` template; its binary and child
IOC names have not been renamed for deployment.

## Build & Deployment

### Building

After relocating the repository, clean and rebuild before using generated IOC
files; they can contain absolute paths to the previous location.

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
