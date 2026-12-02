#!$$IOCTOP/bin/$$IF(TARGET_ARCH,$$TARGET_ARCH,rhel7-x86_64)/ups

epicsEnvSet( "IOCNAME",	  "$$IOCNAME" )
epicsEnvSet( "ENGINEER",  "$$ENGINEER" )
epicsEnvSet( "LOCATION",  "$$LOCATION" )
epicsEnvSet( "IOCSH_PS1", "$(IOCNAME)> " )
epicsEnvSet( "IOC_PV",	  "$$IOC_PV" )
epicsEnvSet( "IOCTOP",	  "$$IOCTOP" )
< envPaths
epicsEnvSet("TOP", "$$TOP")
epicsEnvSet("ACF_FILE", "$(IOCTOP)/iocBoot/templates/unrestricted.acf")
cd("$(IOCTOP)")

# Run common startup commands for linux soft IOC's
< /reg/d/iocCommon/All/pre_linux.cmd

## Register all support components
dbLoadDatabase( "dbd/ups.dbd" )
ups_registerRecordDeviceDriver(pdbbase)


## Set up IOC/hardware links -- LAN connection
##############################################################
$$LOOP(DEVICE)
drvAsynIPPortConfigure("bus$$INDEX", "$$HOST:$$PORT", 0, 0, 0)
modbusInterposeConfig("bus$$INDEX", 0, 2000, 0)
# Unit 1 and function 3 (read holding registers) succeeded in hardware probes.
drvModbusAsynConfigure("ups$$INDEX:1", "bus$$INDEX", 1, 3, -1, 1, "UINT16", 0, "QUINT4_UPS")
drvModbusAsynConfigure("ups$$INDEX:2", "bus$$INDEX", 1, 3, -1, 2, "UINT32_LE", 0, "QUINT4_UPS")
drvModbusAsynConfigure("ups$$INDEX:4", "bus$$INDEX", 1, 3, -1, 4, "UINT16", 0, "QUINT4_UPS")
drvModbusAsynConfigure("ups$$INDEX:16", "bus$$INDEX", 1, 3, -1, 16, "STRING_HIGH_LOW", 0, "QUINT4_UPS")
# Function 16 writes exactly the requested value.
# Positive pollMsec permits initial reads of numeric outputs; write ports do not poll.
drvModbusAsynConfigure("ups$$INDEX:W1", "bus$$INDEX", 1, 16, -1, 1, "UINT16", 1, "QUINT4_UPS")
drvModbusAsynConfigure("ups$$INDEX:W2", "bus$$INDEX", 1, 16, -1, 2, "UINT32_LE", 1, "QUINT4_UPS")
# Relative string ports support Modbus's initial-read cache for string outputs.
drvModbusAsynConfigure("ups$$INDEX:W_DEVICE_NAME", "bus$$INDEX", 1, 16, 4096, 16, "STRING_HIGH_LOW", 1, "QUINT4_UPS")
drvModbusAsynConfigure("ups$$INDEX:W_SYSTEM_NAME", "bus$$INDEX", 1, 16, 4128, 16, "STRING_HIGH_LOW", 1, "QUINT4_UPS")
$$ENDLOOP(DEVICE)

## Load record instances
dbLoadRecords( "db/iocSoft.db", "IOC=$(IOC_PV)")
dbLoadRecords( "db/save_restoreStatus.db", "P=$(IOC_PV):")
$$LOOP(DEVICE)
dbLoadRecords("db/ups.db", "BASE=$$BASE, DEV=ups$$INDEX, SCAN=$$IF(SCAN,$$SCAN,10 second), U32=UINT32_LE, STRING=STRING_HIGH_LOW")
dbLoadRecords("db/upsSettings.db", "BASE=$$BASE, DEV=ups$$INDEX, SCAN=$$IF(SCAN,$$SCAN,10 second), U32=UINT32_LE, STRING=STRING_HIGH_LOW")
dbLoadRecords("db/upsStatus.db", "BASE=$$BASE")
$$ENDLOOP(DEVICE)

## Setup autosave
set_savefile_path( "$(IOC_DATA)/$(IOC)/autosave" )
set_requestfile_path( "$(TOP)/autosave" )
# Also look in the iocData autosave folder for auto generated req files
set_requestfile_path( "$(IOC_DATA)/$(IOC)/autosave" )
save_restoreSet_status_prefix( "$(IOC_PV):" )
save_restoreSet_IncompleteSetsOk( 1 )
save_restoreSet_DatedBackupFiles( 1 )

set_pass0_restoreFile( "autoSettings.sav" )
set_pass0_restoreFile( "$$IOCNAME.sav" )
# Restore UPS values after device initialization and before PINI processing.
set_pass1_restoreFile( "upsSettings.sav" )

# Configure access security: this is required for caPutLog.
asSetFilename("$(ACF_FILE)")

# Set the caPutLog file location
caPutLogFile("$(IOC_DATA)/$(IOC)/logs/caPutLog.log")

# Initialize the IOC and start processing records
iocInit()

# Enable logging
iocLogInit()

# caPutLogInit("HOST:PORT", config)
# config options:
#       caPutLogNone       -1: no logging (disable)
#       caPutLogOnChange    0: log only on value change
#       caPutLogAll         1: log all puts
#       caPutLogAllNoFilter 2: log all puts no filtering on same PV
caPutLogInit("${EPICS_CAPUTLOG_HOST}:${EPICS_CAPUTLOG_PORT}", 0)

# Create autosave files from info directives
makeAutosaveFileFromDbInfo( "$(IOC_DATA)/$(IOC)/autosave/autoSettings.req", "autosaveFields" )
makeAutosaveFileFromDbInfo( "$(IOC_DATA)/$(IOC)/autosave/upsSettings.req", "upsAutosaveFields" )

# Start autosave backups
create_monitor_set( "autoSettings.req", 5, "" )
create_monitor_set( "$$IOCNAME.req", 5, "" )
create_monitor_set( "upsSettings.req", 5, "" )

# All IOCs should dump some common info after initial startup.
< /reg/d/iocCommon/All/post_linux.cmd
