// FF2PSystemInfo bridge DLL.
// Collects a compact one-page hardware/OS summary with lfreist/hwinfo (MIT)
// and returns it as UTF-8 JSON for dynamic loading from FF2P.
// Sound devices and monitors are not part of hwinfo, so a tiny WMI query is added here.

#define NOMINMAX

#include <windows.h>

#include <hwinfo/hwinfo.h>
#include "internal/wmi_wrapper.h"

#include <cstdint>
#include <cwchar>
#include <optional>
#include <string>
#include <string_view>
#include <vector>

namespace {

std::string wide_to_utf8(const wchar_t* text, int length) {
  if (text == nullptr || length <= 0) {
    return {};
  }
  const int size = WideCharToMultiByte(CP_UTF8, 0, text, length, nullptr, 0, nullptr, nullptr);
  if (size <= 0) {
    return {};
  }
  std::string result(static_cast<std::size_t>(size), '\0');
  WideCharToMultiByte(CP_UTF8, 0, text, length, result.data(), size, nullptr, nullptr);
  return result;
}

std::string computer_name() {
  wchar_t buffer[256] = {};
  DWORD length = static_cast<DWORD>(std::size(buffer));
  if (!GetComputerNameW(buffer, &length)) {
    return {};
  }
  return wide_to_utf8(buffer, static_cast<int>(length));
}

std::string escape_json(std::string_view value) {
  std::string result;
  result.reserve(value.size() + 8);
  for (const unsigned char c : value) {
    switch (c) {
      case '"':
        result += "\\\"";
        break;
      case '\\':
        result += "\\\\";
        break;
      case '\b':
        result += "\\b";
        break;
      case '\f':
        result += "\\f";
        break;
      case '\n':
        result += "\\n";
        break;
      case '\r':
        result += "\\r";
        break;
      case '\t':
        result += "\\t";
        break;
      default:
        if (c < 0x20) {
          const char hex[] = "0123456789abcdef";
          result += "\\u00";
          result += hex[(c >> 4) & 0x0f];
          result += hex[c & 0x0f];
        } else {
          result += static_cast<char>(c);
        }
    }
  }
  return result;
}

void add_string(std::string& out, bool& first, std::string_view key, std::string_view value) {
  if (!first) {
    out += ',';
  }
  first = false;
  out += '"';
  out += key;
  out += "\":\"";
  out += escape_json(value);
  out += '"';
}

void add_uint(std::string& out, bool& first, std::string_view key, std::uint64_t value) {
  if (!first) {
    out += ',';
  }
  first = false;
  out += '"';
  out += key;
  out += "\":";
  out += std::to_string(value);
}

void add_double(std::string& out, bool& first, std::string_view key, double value, int precision = 1) {
  if (!first) {
    out += ',';
  }
  first = false;
  out += '"';
  out += key;
  out += "\":";
  out += std::format("{:.{}f}", value, precision);
}

void add_bool(std::string& out, bool& first, std::string_view key, bool value) {
  if (!first) {
    out += ',';
  }
  first = false;
  out += '"';
  out += key;
  out += "\":";
  out += value ? "true" : "false";
}

void add_string_array(std::string& out, bool& first, std::string_view key, const std::vector<std::string>& values) {
  if (!first) {
    out += ',';
  }
  first = false;
  out += '"';
  out += key;
  out += "\":[";
  bool first_value = true;
  for (const auto& value : values) {
    if (!first_value) {
      out += ',';
    }
    first_value = false;
    out += '"';
    out += escape_json(value);
    out += '"';
  }
  out += ']';
}

std::string optional_text(const std::optional<std::string>& value) {
  return value.value_or("");
}

std::uint64_t bytes_value(const std::optional<hwinfo::Bytes>& value) {
  return value.has_value() ? value->value : 0;
}

std::uint64_t bytes_value(const hwinfo::Bytes& value) {
  return value.value;
}

std::uint64_t hertz_value(const std::optional<hwinfo::Hertz>& value) {
  return value.has_value() ? value->value : 0;
}

void append_computer(std::string& out, const hwinfo::result<hwinfo::Computer>& computer) {
  std::string object = "{";
  bool first = true;
  if (computer.has_value()) {
    add_string(object, first, "vendor", optional_text(computer->vendor));
    add_string(object, first, "model", optional_text(computer->model));
    add_string(object, first, "chassis", std::string(hwinfo::to_string(computer->chassis)));
  } else {
    add_string(object, first, "vendor", "");
    add_string(object, first, "model", "");
    add_string(object, first, "chassis", "");
  }
  object += '}';
  out += ",\"computer\":" + object;
}

void append_os(std::string& out, const hwinfo::result<hwinfo::Os>& os) {
  std::string object = "{";
  bool first = true;
  if (os.has_value()) {
    add_string(object, first, "name", os->name);
    add_string(object, first, "marketingName", os->marketing_name);
    add_string(object, first, "version", os->version);
    add_string(object, first, "build", optional_text(os->build));
    add_string(object, first, "kernel", os->kernel);
    add_string(object, first, "architecture", os->architecture);
    add_uint(object, first, "bits", os->bits);
  } else {
    add_string(object, first, "name", "");
    add_string(object, first, "marketingName", "");
    add_string(object, first, "version", "");
    add_string(object, first, "build", "");
    add_string(object, first, "kernel", "");
    add_string(object, first, "architecture", "");
    add_uint(object, first, "bits", 0);
  }
  object += '}';
  out += ",\"os\":" + object;
}

void append_cpus(std::string& out, const hwinfo::result<std::vector<hwinfo::Cpu>>& cpus) {
  out += ",\"cpus\":[";
  bool first_cpu = true;
  if (cpus.has_value()) {
    for (const auto& cpu : *cpus) {
      if (!first_cpu) {
        out += ',';
      }
      first_cpu = false;
      std::string object = "{";
      bool first = true;
      add_string(object, first, "vendor", cpu.vendor);
      add_string(object, first, "model", cpu.model);
      add_uint(object, first, "physicalCores", cpu.physical_cores);
      add_uint(object, first, "logicalCores", cpu.logical_cores);

      std::uint64_t max_frequency = 0;
      std::uint64_t cache_l2 = 0;
      std::uint64_t cache_l3 = 0;
      for (const auto& core : cpu.cores) {
        const auto core_max = hertz_value(core.max_frequency);
        if (core_max > max_frequency) {
          max_frequency = core_max;
        }
        if (core.base_frequency.has_value() && core.base_frequency->value > max_frequency) {
          max_frequency = core.base_frequency->value;
        }
        if (core.cache.l2.has_value() && core.cache.l2->value > cache_l2) {
          cache_l2 = core.cache.l2->value;
        }
        if (core.cache.l3.has_value() && core.cache.l3->value > cache_l3) {
          cache_l3 = core.cache.l3->value;
        }
      }
      add_uint(object, first, "maxFrequencyHz", max_frequency);
      add_uint(object, first, "cacheL2Bytes", cache_l2);
      add_uint(object, first, "cacheL3Bytes", cache_l3);
      object += '}';
      out += object;
    }
  }
  out += ']';
}

void append_memory(std::string& out, const hwinfo::result<hwinfo::Memory>& memory) {
  std::string object = "{";
  bool first = true;
  add_uint(object, first, "totalBytes", memory.has_value() ? bytes_value(memory->total) : 0);
  add_uint(object, first, "slots", memory.has_value() && memory->slots.has_value() ? *memory->slots : 0);
  add_uint(object, first, "maxCapacityBytes",
           memory.has_value() ? bytes_value(memory->max_capacity) : 0);
  object += ",\"modules\":[";
  bool first_module = true;
  if (memory.has_value() && memory->modules.has_value()) {
    for (const auto& module : *memory->modules) {
      if (!first_module) {
        object += ',';
      }
      first_module = false;
      std::string item = "{";
      bool f = true;
      add_string(item, f, "name", optional_text(module.name));
      add_string(item, f, "vendor", optional_text(module.vendor));
      add_string(item, f, "model", optional_text(module.model));
      add_string(item, f, "type", optional_text(module.type));
      add_uint(item, f, "sizeBytes", bytes_value(module.size));
      add_uint(item, f, "frequencyHz", hertz_value(module.frequency));
      item += '}';
      object += item;
    }
  }
  object += "]}";
  out += ",\"memory\":" + object;
}

void append_mainboard(std::string& out, const hwinfo::result<hwinfo::Mainboard>& board) {
  std::string object = "{";
  bool first = true;
  if (board.has_value()) {
    add_string(object, first, "vendor", optional_text(board->vendor));
    add_string(object, first, "name", optional_text(board->name));
    add_string(object, first, "version", optional_text(board->version));
    add_string(object, first, "firmwareVendor", optional_text(board->firmware_vendor));
    add_string(object, first, "firmwareVersion", optional_text(board->firmware_version));
    if (board->firmware_date.has_value()) {
      add_string(object, first, "firmwareDate", std::format("{:%Y-%m-%d}", *board->firmware_date));
    } else {
      add_string(object, first, "firmwareDate", "");
    }
  } else {
    add_string(object, first, "vendor", "");
    add_string(object, first, "name", "");
    add_string(object, first, "version", "");
    add_string(object, first, "firmwareVendor", "");
    add_string(object, first, "firmwareVersion", "");
    add_string(object, first, "firmwareDate", "");
  }
  object += '}';
  out += ",\"mainboard\":" + object;
}

void append_gpus(std::string& out, const hwinfo::result<std::vector<hwinfo::Gpu>>& gpus) {
  out += ",\"gpus\":[";
  bool first_gpu = true;
  if (gpus.has_value()) {
    for (const auto& gpu : *gpus) {
      if (!first_gpu) {
        out += ',';
      }
      first_gpu = false;
      std::string object = "{";
      bool first = true;
      add_string(object, first, "vendor", gpu.vendor);
      add_string(object, first, "name", gpu.name);
      add_string(object, first, "type", std::string(hwinfo::to_string(gpu.type)));
      std::uint64_t memory = 0;
      if (gpu.dedicated_memory.has_value()) {
        memory = gpu.dedicated_memory->value;
      } else if (gpu.shared_memory.has_value()) {
        memory = gpu.shared_memory->value;
      }
      add_uint(object, first, "memoryBytes", memory);
      add_string(object, first, "driverVersion", optional_text(gpu.driver_version));
      object += '}';
      out += object;
    }
  }
  out += ']';
}

void append_disks(std::string& out, const hwinfo::result<std::vector<hwinfo::Disk>>& disks) {
  out += ",\"disks\":[";
  bool first_disk = true;
  if (disks.has_value()) {
    for (const auto& disk : *disks) {
      if (!first_disk) {
        out += ',';
      }
      first_disk = false;
      std::string object = "{";
      bool first = true;
      add_string(object, first, "vendor", optional_text(disk.vendor));
      add_string(object, first, "model", optional_text(disk.model));
      add_uint(object, first, "sizeBytes", bytes_value(disk.size));
      add_string(object, first, "bus", std::string(hwinfo::to_string(disk.bus)));
      std::vector<std::string> mounts;
      for (const auto& mount : disk.mount_points) {
        std::string text = mount.path.string();
        if (mount.filesystem.has_value() && !mount.filesystem->empty()) {
          text += " (" + *mount.filesystem + ")";
        }
        mounts.push_back(std::move(text));
      }
      add_string_array(object, first, "mounts", mounts);
      object += '}';
      out += object;
    }
  }
  out += ']';
}

void append_network(std::string& out, const hwinfo::result<std::vector<hwinfo::NetworkInterface>>& nics) {
  out += ",\"network\":[";
  bool first_nic = true;
  if (nics.has_value()) {
    for (const auto& nic : *nics) {
      if (nic.is_loopback) {
        continue;
      }
      if (!first_nic) {
        out += ',';
      }
      first_nic = false;
      std::string object = "{";
      bool first = true;
      add_string(object, first, "name", nic.name);
      add_string(object, first, "description", optional_text(nic.description));
      add_bool(object, first, "isUp", nic.is_up);
      add_string(object, first, "mac", optional_text(nic.mac));
      add_string_array(object, first, "ipv4", nic.ipv4);
      add_string_array(object, first, "ipv6", nic.ipv6);
      object += '}';
      out += object;
    }
  }
  out += ']';
}

void append_sound(std::string& out) {
  out += ",\"sound\":[";
  bool first_sound = true;

  if (auto rows = hwinfo::internal::wmi::query("Win32_SoundDevice", {"Name", "Manufacturer", "Status"}); rows) {
      for (const auto& row : *rows) {
        const auto name = row.string("Name");
        if (!name.has_value() || name->empty()) {
          continue;
        }
        if (!first_sound) {
          out += ',';
        }
        first_sound = false;
        std::string object = "{";
        bool first = true;
        add_string(object, first, "name", *name);
        add_string(object, first, "manufacturer", row.string("Manufacturer").value_or(""));
        add_string(object, first, "status", row.string("Status").value_or(""));
        object += '}';
        out += object;
      }
  }
  out += ']';
}

struct ActiveMonitor {
  std::string name;
  int width = 0;
  int height = 0;
};

BOOL CALLBACK monitor_enum_proc(HMONITOR monitor, HDC, LPRECT, LPARAM data) {
  MONITORINFOEXW info = {};
  info.cbSize = sizeof(info);
  if (!GetMonitorInfoW(monitor, &info)) {
    return TRUE;
  }
  ActiveMonitor entry;
  entry.width = info.rcMonitor.right - info.rcMonitor.left;
  entry.height = info.rcMonitor.bottom - info.rcMonitor.top;
  DISPLAY_DEVICEW device = {};
  device.cb = sizeof(device);
  if (EnumDisplayDevicesW(info.szDevice, 0, &device, 0) && device.DeviceString[0] != L'\0') {
    entry.name = wide_to_utf8(device.DeviceString, static_cast<int>(wcslen(device.DeviceString)));
  } else {
    entry.name = wide_to_utf8(info.szDevice, static_cast<int>(wcslen(info.szDevice)));
  }
  reinterpret_cast<std::vector<ActiveMonitor>*>(data)->push_back(std::move(entry));
  return TRUE;
}

void append_monitors(std::string& out) {
  std::vector<ActiveMonitor> monitors;
  EnumDisplayMonitors(nullptr, nullptr, monitor_enum_proc, reinterpret_cast<LPARAM>(&monitors));
  out += ",\"monitors\":[";
  bool first = true;
  for (const auto& monitor : monitors) {
    if (!first) {
      out += ',';
    }
    first = false;
    std::string object = "{";
    bool first_field = true;
    add_string(object, first_field, "name", monitor.name);
    add_uint(object, first_field, "width", static_cast<std::uint64_t>(monitor.width));
    add_uint(object, first_field, "height", static_cast<std::uint64_t>(monitor.height));
    object += '}';
    out += object;
  }
  out += ']';
}

void append_batteries(std::string& out, const hwinfo::result<std::vector<hwinfo::Battery>>& batteries) {
  out += ",\"batteries\":[";
  bool first_battery = true;
  if (batteries.has_value()) {
    for (const auto& battery : *batteries) {
      if (!first_battery) {
        out += ',';
      }
      first_battery = false;
      std::string object = "{";
      bool first = true;
      add_string(object, first, "vendor", optional_text(battery.vendor));
      add_string(object, first, "model", optional_text(battery.model));
      add_string(object, first, "technology", optional_text(battery.technology));
      add_double(object, first, "designCapacityWh",
                 battery.design_capacity.has_value() ? battery.design_capacity->to(hwinfo::EnergyUnit::Wh) : 0.0);
      add_double(object, first, "fullChargeCapacityWh",
                 battery.full_charge_capacity.has_value()
                     ? battery.full_charge_capacity->to(hwinfo::EnergyUnit::Wh)
                     : 0.0);
      object += '}';
      out += object;
    }
  }
  out += ']';
}

std::string collect_json() {
  std::string out = "{\"ok\":true,\"computerName\":\"";
  out += escape_json(computer_name());
  out += '"';

  append_computer(out, hwinfo::computer());
  append_os(out, hwinfo::os());
  append_cpus(out, hwinfo::cpus());
  append_memory(out, hwinfo::memory());
  append_mainboard(out, hwinfo::mainboard());
  append_gpus(out, hwinfo::gpus(hwinfo::GpuQuery::os_only()));
  append_disks(out, hwinfo::disks());
  append_network(out, hwinfo::network_interfaces());
  append_sound(out);
  append_monitors(out);
  append_batteries(out, hwinfo::batteries());

  out += '}';
  return out;
}

}  // namespace

#if defined(_M_IX86)
// MSVC decorates __stdcall exports on x86; expose the same undecorated name as on x64.
#pragma comment(linker, "/EXPORT:ff2p_system_info_json=_ff2p_system_info_json@0")
#define FF2P_BRIDGE_EXPORT
#else
#define FF2P_BRIDGE_EXPORT __declspec(dllexport)
#endif

extern "C" FF2P_BRIDGE_EXPORT const char* __stdcall ff2p_system_info_json() {
  try {
    static std::string payload;
    payload = collect_json();
    return payload.c_str();
  } catch (const std::exception& error) {
    static std::string failed;
    failed = std::string("{\"ok\":false,\"error\":\"") + escape_json(error.what()) + "\"}";
    return failed.c_str();
  } catch (...) {
    static std::string failed = "{\"ok\":false,\"error\":\"unknown error\"}";
    return failed.c_str();
  }
}
