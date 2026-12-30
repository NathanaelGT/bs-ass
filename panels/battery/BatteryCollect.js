.pragma library

function collectScript() {
  return [
    "hwmon_find() { for n in \"$@\"; do for h in /sys/class/hwmon/hwmon*; do [ \"$(cat $h" +
      "/name 2>/dev/null)\" = \"$n\" ] && echo $h && return; done; done; }",
    "c1=$(grep '^cpu ' /proc/stat)",
    "p1=$(grep '^cpu[0-9]' /proc/stat)",
    "igpu_card=$(for c in /sys/class/drm/card[0-9]*; do [ \"$(basename \"$(readlink $c/de" +
      "vice/driver 2>/dev/null)\")\" = \"amdgpu\" ] && echo $c && break; done)",
    "gm=\"$igpu_card/device/gpu_metrics\"",
    "gm_rev=$(od -A n -t u1 -j 2 -N 2 \"$gm\" 2>/dev/null | tr -s ' ')",
    "pm_rev=$(od -A n -t x4 /sys/kernel/ryzen_smu_drv/pm_table_version 2>/dev/null | tr -d ' ')",
    "power=$(for k in 1 2 3 4; do if [ \"$pm_rev\" = \"004c0009\" ]; then od -A n -t f4 -" +
      "v -w4 /sys/kernel/ryzen_smu_drv/pm_table | awk 'NR==197{g=$1} NR==492{l=$1} NR>=514&" +
      "&NR<=521{c+=$1} END{print g, l+c}'; elif [ \"$gm_rev\" = \" 2 1\" ]; then od -A n -t" +
      " u2 -w18 -j 46 -N 18 \"$gm\" | awk '{c=0; for(i=2;i<=9;i++) c+=$i; print ($1-c)/1000" +
      ", c/1000}'; fi; sleep 0.05; done | awk '{g+=$1; c+=$2; n++} END{if(n>0){g/=n; c/=n} " +
      "printf \"%.2f %.2f\", (g>0)?g:0, c}')",
    "read -r igpu_watt cpu_watt <<< \"$power\"",
    "c2=$(grep '^cpu ' /proc/stat)",
    "p2=$(grep '^cpu[0-9]' /proc/stat)",
    "set -- $c1; u1=$2; n1=$3; s1=$4; i1=$5; io1=$6; irq1=$7; si1=$8; st1=$9",
    "set -- $c2; u2=$2; n2=$3; s2=$4; i2=$5; io2=$6; irq2=$7; si2=$8; st2=$9",
    "total1=$((u1+n1+s1+i1+io1+irq1+si1+st1))",
    "total2=$((u2+n2+s2+i2+io2+irq2+si2+st2))",
    "idle1=$((i1+io1))",
    "idle2=$((i2+io2))",
    "core_pcts=$(paste <(echo \"$p1\") <(echo \"$p2\") | awk '{a=$2+$3+$4+$7+$8+$9; b=$5+" +
      "$6; ta=a+b; c=$13+$14+$15+$18+$19+$20; d=$16+$17; tc=c+d; dt=tc-ta; di=d-b; v=(dt>0)" +
      "?(dt-di)/dt*100:0; printf \"%s%.1f\", (NR>1?\" \":\"\"), v}')",
    "cpu_threads=$(nproc)",
    "cpu_usage=$(awk -v t1=$total1 -v t2=$total2 -v i1=$idle1 -v i2=$idle2 'BEGIN{dt=t2-t" +
      "1; di=i2-i1; if(dt>0) printf \"%.1f\", (dt-di)/dt*100; else print 0}')",
    "cpu_temp=$(awk '{printf \"%.1f\", $1/1000}' \"$(hwmon_find k10temp coretemp)/temp1_i" +
      "nput\" 2>/dev/null)",
    "cpu_name=$(grep -m1 'model name' /proc/cpuinfo | cut -d':' -f2 | sed 's/^ *//')",
    "cpu_clock=$(awk '/^cpu MHz/ {s+=$4; n++} END {if(n>0) printf \"%.2f\", s/n/1000; els" +
      "e print 0}' /proc/cpuinfo)",
    "mem_line=$(free -b | awk '/^Mem:/ {print $3, $2}')",
    "set -- $mem_line; mem_used=$1; mem_total=$2",
    "zram_used=$(cat /sys/block/zram*/mm_stat 2>/dev/null | awk '{sum+=$3} END{print sum+0}')",
    "zswap_pool=$(awk '/^Zswap:/ {print $2*1024}' /proc/meminfo)",
    "swapfile_used=$(awk '/swapfile/ {sum+=$4} END{print sum*1024+0}' /proc/swaps)",
    "tmpfs_used=$(df -B1 -t tmpfs --output=used 2>/dev/null | awk 'NR>1 {sum+=$1} END{pri" +
      "nt sum+0}')",
    "shmem=$(awk '/^Shmem:/ {print $2*1024}' /proc/meminfo)",
    "spd_file=$(ls /sys/bus/i2c/devices/*/eeprom 2>/dev/null | head -n1)",
    "spd_type=$(dd if=\"$spd_file\" bs=1 skip=2 count=1 2>/dev/null | od -A n -t u1 | awk" +
      " '{print int($1/16)}')",
    "spd_tck=$(dd if=\"$spd_file\" bs=1 skip=20 count=2 2>/dev/null | od -A n -t u1 | awk" +
      " '{print $1+$2*256}')",
    "igpu_usage=$(cat \"$igpu_card/device/gpu_busy_percent\" 2>/dev/null || echo 0)",
    "igpu_hwmon=$(hwmon_find amdgpu)",
    "igpu_temp=$(awk '{printf \"%.1f\", $1/1000}' \"$igpu_hwmon/temp1_input\" 2>/dev/null" +
      " || echo 0)",
    "igpu_freq=$(cat \"$igpu_hwmon/freq1_input\" 2>/dev/null | awk '{printf \"%.0f\", $1/" +
      "1000000}')",
    "igpu_freq_max=$(awk -F'[: ]+' 'END{print $2+0}' \"$igpu_card/device/pp_dpm_sclk\" 2>" +
      "/dev/null)",
    "igpu_usage=$(awk -v u=\"$igpu_usage\" -v f=\"$igpu_freq\" -v m=\"$igpu_freq_max\" 'B" +
      "EGIN{printf \"%.1f\", (f>0&&m>0)?u*f/m:u}')",
    "igpu_vram_used=$(cat \"$igpu_card/device/mem_info_vram_used\" 2>/dev/null || echo 0)",
    "igpu_vram_total=$(cat \"$igpu_card/device/mem_info_vram_total\" 2>/dev/null || echo 0)",
    "igpu_name=$(cat \"$igpu_card/device/product_name\" 2>/dev/null || echo \"$cpu_name\"" +
      " | sed -n 's/.*Radeon \\(.*\\) Graphics.*/AMD Radeon \\1/p')",
    "cpu_name=$(echo \"$cpu_name\" | sed 's/ w\\/ .*//')",
    "echo \"cpu_usage=$cpu_usage\"",
    "echo \"cpu_temp=$cpu_temp\"",
    "echo \"cpu_watt=$cpu_watt\"",
    "echo \"cpu_name=$cpu_name\"",
    "echo \"cpu_clock=$cpu_clock\"",
    "echo \"cpu_cores=$core_pcts\"",
    "echo \"cpu_threads=$cpu_threads\"",
    "echo \"mem_used=$mem_used\"",
    "echo \"mem_total=$mem_total\"",
    "echo \"zram_used=$zram_used\"",
    "echo \"zswap_pool=$zswap_pool\"",
    "echo \"swapfile_used=$swapfile_used\"",
    "echo \"tmpfs_used=$tmpfs_used\"",
    "echo \"shmem=$shmem\"",
    "echo \"spd_type=$spd_type\"",
    "echo \"spd_tck=$spd_tck\"",
    "echo \"igpu_usage=$igpu_usage\"",
    "echo \"igpu_temp=$igpu_temp\"",
    "echo \"igpu_watt=$igpu_watt\"",
    "echo \"igpu_freq=$igpu_freq\"",
    "echo \"igpu_name=$igpu_name\"",
    "echo \"igpu_vram_used=$igpu_vram_used\"",
    "echo \"igpu_vram_total=$igpu_vram_total\""
  ].join("\n")
}

function parseStats(root, text) {
  const lines = text.split("\n")
  for (let i = 0; i < lines.length; i++) {
    const m = lines[i].match(/^(\w+)=(.*)$/)
    if (!m) {
      continue
    }
    const key = m[1]
    const val = m[2].trim()
    const num = parseFloat(val)
    if (key === "cpu_usage") {
      root.cpuUsage = isNaN(num) ? 0 : num
    } else if (key === "cpu_temp") {
      root.cpuTemp = val.length > 0 && !isNaN(num) ? num : -1
    } else if (key === "cpu_watt") {
      root.cpuWatt = isNaN(num) ? 0 : num
    } else if (key === "cpu_name") {
      root.cpuName = val
    } else if (key === "cpu_clock") {
      root.cpuClock = isNaN(num) ? 0 : num
    } else if (key === "cpu_cores") {
      root.cpuCores = val.length > 0 ? val.split(" ").map(parseFloat) : []
    } else if (key === "cpu_threads") {
      root.cpuThreads = isNaN(parseInt(val)) ? 0 : parseInt(val)
    } else if (key === "mem_used") {
      root.memUsed = isNaN(num) ? 0 : num
    } else if (key === "mem_total") {
      root.memTotal = isNaN(num) ? 0 : num
    } else if (key === "zram_used") {
      root.zramUsed = isNaN(num) ? 0 : num
    } else if (key === "zswap_pool") {
      root.zswapPool = isNaN(num) ? 0 : num
    } else if (key === "swapfile_used") {
      root.swapfileUsed = isNaN(num) ? 0 : num
    } else if (key === "tmpfs_used") {
      root.tmpfsUsed = isNaN(num) ? 0 : num
    } else if (key === "shmem") {
      root.shmemUsed = isNaN(num) ? 0 : num
    } else if (key === "spd_type") {
      root.spdType = isNaN(num) ? 0 : num
    } else if (key === "spd_tck") {
      root.spdTck = isNaN(num) ? 0 : num
    } else if (key === "igpu_usage") {
      root.igpuUsage = isNaN(num) ? 0 : num
    } else if (key === "igpu_temp") {
      root.igpuTemp = isNaN(num) ? 0 : num
    } else if (key === "igpu_watt") {
      root.igpuWatt = isNaN(num) ? 0 : num
    } else if (key === "igpu_freq") {
      root.igpuClock = isNaN(num) ? 0 : num
    } else if (key === "igpu_name") {
      root.igpuName = val
    } else if (key === "igpu_vram_used") {
      root.igpuVramUsed = isNaN(num) ? 0 : num
    } else if (key === "igpu_vram_total") {
      root.igpuVramTotal = isNaN(num) ? 0 : num
    }
  }
  root.primed = true
}
