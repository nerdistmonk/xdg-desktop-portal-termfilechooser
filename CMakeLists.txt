cmake_minimum_required(VERSION 3.16)
project(xdg-desktop-portal-termfilechooser VERSION 1.5.0 LANGUAGES C)

include(GNUInstallDirs)
find_package(PkgConfig REQUIRED)

set(CMAKE_C_STANDARD 11)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_EXTENSIONS OFF)

set(SD_BUS_PROVIDER "auto" CACHE STRING "Provider of the sd-bus library (auto, libsystemd, libelogind, basu)")
set_property(CACHE SD_BUS_PROVIDER PROPERTY STRINGS auto libsystemd libelogind basu)
option(WITH_SYSTEMD "Install systemd user service unit" ON)
option(WITH_MAN_PAGES "Generate and install man pages" ON)
option(USE_SYSTEM_INIH "Link the system inih instead of the bundled src/inih" OFF)

if(USE_SYSTEM_INIH)
  pkg_check_modules(INIH REQUIRED IMPORTED_TARGET inih)
endif()

if(SD_BUS_PROVIDER STREQUAL "auto")
  set(_providers libsystemd libelogind basu)
else()
  set(_providers ${SD_BUS_PROVIDER})
endif()
set(SDBUS_NAME "")
foreach(_p IN LISTS _providers)
  pkg_check_modules(SDBUS IMPORTED_TARGET ${_p})
  if(SDBUS_FOUND)
    set(SDBUS_NAME ${_p})
    break()
  endif()
endforeach()
if(NOT SDBUS_NAME)
  message(FATAL_ERROR "No sd-bus provider found (tried: ${_providers})")
endif()
string(TOUPPER ${SDBUS_NAME} SDBUS_DEFINE)

add_executable(xdg-desktop-portal-termfilechooser
  src/core/config.c
  src/core/logger.c
  src/core/main.c
  src/core/request.c
  src/filechooser/filechooser.c
  src/filechooser/uri.c
)
if(USE_SYSTEM_INIH)
  target_link_libraries(xdg-desktop-portal-termfilechooser PRIVATE PkgConfig::INIH)
else()
  target_sources(xdg-desktop-portal-termfilechooser PRIVATE src/inih/ini.c)
  target_include_directories(xdg-desktop-portal-termfilechooser PRIVATE src/inih)
endif()
target_include_directories(xdg-desktop-portal-termfilechooser PRIVATE include)
target_compile_definitions(xdg-desktop-portal-termfilechooser PRIVATE
  _POSIX_C_SOURCE=200809L
  HAVE_${SDBUS_DEFINE}=1
  TERMFILECHOOSER_VERSION="${PROJECT_VERSION}"
  SYSCONFDIR="${CMAKE_INSTALL_FULL_SYSCONFDIR}"
  DATADIR="${CMAKE_INSTALL_FULL_DATADIR}"
)
target_compile_options(xdg-desktop-portal-termfilechooser PRIVATE
  -Wall -Wextra -Werror
  -Wno-missing-braces -Wno-missing-field-initializers -Wno-unused-parameter
)
target_link_libraries(xdg-desktop-portal-termfilechooser PRIVATE
  PkgConfig::SDBUS rt)

install(TARGETS xdg-desktop-portal-termfilechooser
  RUNTIME DESTINATION ${CMAKE_INSTALL_LIBEXECDIR})

set(libexecdir ${CMAKE_INSTALL_FULL_LIBEXECDIR})
set(systemd_service "")

set(_systemd_unit_dir "")
if(SDBUS_NAME STREQUAL "libsystemd" AND WITH_SYSTEMD)
  pkg_check_modules(SYSTEMD REQUIRED systemd)
elseif(WITH_SYSTEMD)
  pkg_check_modules(SYSTEMD systemd)
endif()
if(SYSTEMD_FOUND AND WITH_SYSTEMD)
  pkg_get_variable(_systemd_unit_dir systemd systemduserunitdir)
  string(REPLACE "\${prefix}" "${CMAKE_INSTALL_PREFIX}" _systemd_unit_dir "${_systemd_unit_dir}")
  set(_unit xdg-desktop-portal-termfilechooser.service)
  set(systemd_service "SystemdService=${_unit}")
  configure_file(contrib/systemd/${_unit}.in ${_unit} @ONLY)
  install(FILES ${CMAKE_CURRENT_BINARY_DIR}/${_unit} DESTINATION ${_systemd_unit_dir})
endif()

set(_dbus_service org.freedesktop.impl.portal.desktop.termfilechooser.service)
configure_file(${_dbus_service}.in ${_dbus_service} @ONLY)
install(FILES ${CMAKE_CURRENT_BINARY_DIR}/${_dbus_service}
  DESTINATION ${CMAKE_INSTALL_DATADIR}/dbus-1/services)

install(FILES termfilechooser.portal
  DESTINATION ${CMAKE_INSTALL_DATADIR}/xdg-desktop-portal/portals)

install(DIRECTORY contrib/
  DESTINATION ${CMAKE_INSTALL_DATADIR}/xdg-desktop-portal-termfilechooser
  USE_SOURCE_PERMISSIONS)

if(WITH_MAN_PAGES)
  find_program(SCDOC scdoc)
  if(SCDOC)
    set(_man xdg-desktop-portal-termfilechooser.5)
    add_custom_command(
      OUTPUT ${_man}
      COMMAND ${SCDOC} < ${CMAKE_CURRENT_SOURCE_DIR}/${_man}.scd > ${_man}
      DEPENDS ${_man}.scd
      VERBATIM)
    add_custom_target(man ALL DEPENDS ${CMAKE_CURRENT_BINARY_DIR}/${_man})
    install(FILES ${CMAKE_CURRENT_BINARY_DIR}/${_man}
      DESTINATION ${CMAKE_INSTALL_MANDIR}/man5)
  else()
    message(STATUS "scdoc not found, skipping man page")
  endif()
endif()
