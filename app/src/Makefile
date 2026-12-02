TOP=../..

include $(TOP)/configure/CONFIG
#----------------------------------------
#  ADD MACRO DEFINITIONS AFTER THIS LINE
#=============================

#=============================
# Build an ioc application
# Use PROD_IOC_RTEMS for RTEMS only
# Use PROD_IOC_Linux for Linux only
PROD_IOC = ups

# ups.dbd will be created and installed
DBD += ups.dbd

# ups.dbd will be made up from these files:
ups_DBD += base.dbd
ups_DBD += iocAdmin.dbd
ups_DBD += asSupport.dbd
ups_DBD += asyn.dbd
ups_DBD += drvAsynIPPort.dbd
ups_DBD += caPutLog.dbd
ups_DBD += modbusSupport.dbd

# <name>_registerRecordDeviceDriver.cpp will be created from <name>.dbd
ups_SRCS += ups_registerRecordDeviceDriver.cpp
ups_SRCS_DEFAULT += upsMain.cpp

ups_LIBS += devIocStats
ups_LIBS += autosave
ups_LIBS += modbus
ups_LIBS += asyn
ups_LIBS += caPutLog
ups_LIBS += $(EPICS_BASE_IOC_LIBS)

#===========================

include $(TOP)/configure/RULES
#----------------------------------------
#  ADD RULES AFTER THIS LINE

