# ====== 状态栏性能指标，仅读取内核统计，不需要管理员权限 ======
import argparse
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import time

PROC = Path('/proc')
SYS = Path('/sys')
# 黄、红阈值按原方案分别减 10；升降级均持续 6 秒后生效。
THRESHOLDS = {'cpu': (60, 80), 'gpu': (75, 85), 'memory': (65, 80), 'temperature': (65, 75)}

ICONS = {'cpu': '', 'gpu': '󰢮', 'memory': '', 'temperature': '', 'disk': '󰋊'}


def read(path):
	try:
		return path.read_text().strip()
	except OSError:
		return ''


def number(path):
	try:
		return float(read(path))
	except ValueError:
		return None


def command(args):
	try:
		result = subprocess.run(args, capture_output=True, text=True, timeout=2, check=True)
		return result.stdout.strip()
	except (OSError, subprocess.SubprocessError):
		return ''


def size(value):
	# 容量按 1024 换算，按用户习惯将单位标签统一写为 KB、MB、GB。
	for unit in ('B', 'KB', 'MB', 'GB', 'TB'):
		if abs(value) < 1024 or unit == 'TB':
			return f'{value:.1f} {unit}'
		value /= 1024


def gb(value):
	return f'{value / 1024 ** 3:.1f}'


def temp_text(value):
	return '不可用' if value is None else f'{value:.0f}°C'


def output(text, tooltip, css='normal', value=None):
	return {'text': text, 'tooltip': tooltip, 'class': css, '_value': value}


def cpu_temperature():
	preferred = []
	fallback = []
	for hwmon in sorted((SYS / 'class/hwmon').glob('hwmon*')):
		name = read(hwmon / 'name')
		if name not in ('k10temp', 'coretemp', 'zenpower', 'acpitz', 'cpu_thermal'):
			continue
		for sensor in sorted(hwmon.glob('temp*_input')):
			value = number(sensor)
			if value is None:
				continue
			label = read(sensor.with_name(sensor.name.replace('_input', '_label')))
			value /= 1000
			if label in ('Tctl', 'Tdie') or label.startswith('Package id'):
				preferred.append(value)
			else:
				fallback.append(value)
	values = preferred or fallback
	if not values:
		for zone in (SYS / 'class/thermal').glob('thermal_zone*'):
			if read(zone / 'type') == 'x86_pkg_temp':
				value = number(zone / 'temp')
				if value is not None:
					values.append(value / 1000)
	return max(values) if values else None


def gpu_device():
	# 设备编号不固定，按 PCI 厂商识别 AMD/NVIDIA。
	devices = sorted((SYS / 'class/drm').glob('card[0-9]*'))
	for card in devices:
		if not re.fullmatch(r'card\d+', card.name):
			continue
		device = card / 'device'
		if read(device / 'vendor') in ('0x1002', '0x10de'):
			return device
	return None


def gpu_name(device):
	if device is None:
		return 'GPU'
	info = dict(line.split('=', 1) for line in read(device / 'uevent').splitlines() if '=' in line)
	address = info.get('PCI_SLOT_NAME', '')
	name = command(['lspci', '-s', address]) if address else ''
	return name.split(': ', 1)[-1] if name else f'GPU {address}'.strip()


def gpu_stats(device):
	result = {'usage': None, 'used': None, 'total': None, 'temperature': None, 'sleeping': False}
	if device is None:
		return result
	if read(device / 'power/runtime_status') == 'suspended':
		result['sleeping'] = True
		return result
	if read(device / 'vendor') == '0x10de':
		smi = os.environ.get('NVIDIA_SMI') or shutil.which('nvidia-smi')
		if not smi:
			return result
		# 只查询目标独显；休眠时跳过查询，避免为刷新状态栏唤醒独显。
		address = device.resolve().name
		data = command([smi, '-i', address,
			'--query-gpu=utilization.gpu,memory.used,memory.total,temperature.gpu',
			'--format=csv,noheader,nounits'])
		parts = data.split(',')
		if len(parts) == 4:
			for key, value in zip(('usage', 'used', 'total', 'temperature'), parts, strict=True):
				try:
					result[key] = float(value.strip())
				except ValueError:
					pass
			# nvidia-smi 的显存原始单位为 MiB，转换为字节后统一显示 GB。
			for key in ('used', 'total'):
				if result[key] is not None:
					result[key] *= 1024 ** 2
	else:
		result['usage'] = number(device / 'gpu_busy_percent')
		result['used'] = number(device / 'mem_info_vram_used')
		result['total'] = number(device / 'mem_info_vram_total')
		for hwmon in sorted((device / 'hwmon').glob('hwmon*')):
			for sensor in sorted(hwmon.glob('temp*_input')):
				label = read(sensor.with_name(sensor.name.replace('_input', '_label')))
				value = number(sensor)
				if value is not None and (label == 'edge' or result['temperature'] is None):
					result['temperature'] = value / 1000
	return result


def cpu_ticks():
	result = {}
	for line in read(PROC / 'stat').splitlines():
		parts = line.split()
		if not parts or not re.fullmatch(r'cpu\d*', parts[0]):
			continue
		values = list(map(int, parts[1:9]))
		result[parts[0]] = (sum(values), values[3] + values[4])
	return result


def cpu_frequency():
	values = [number(path) for path in (SYS / 'devices/system/cpu').glob('cpu[0-9]*/cpufreq/scaling_cur_freq')]
	values = [value / 1_000_000 for value in values if value is not None]
	if not values:
		values = [float(value) / 1000 for value in re.findall(r'^cpu MHz\s*:\s*([\d.]+)', read(PROC / 'cpuinfo'), re.M)]
	return f'{sum(values) / len(values):.2f} GHz' if values else '不可用'


class Cpu:
	def __init__(self):
		self.previous = cpu_ticks()

	def sample(self):
		current = cpu_ticks()
		usages = {}
		for name, (total, idle) in current.items():
			old_total, old_idle = self.previous.get(name, (total, idle))
			delta = total - old_total
			usages[name] = max(0, min(100, 100 * (1 - (idle - old_idle) / delta))) if delta > 0 else None
		self.previous = current
		usage = usages.get('cpu')
		cores = [f'{name.upper():<6} {value:>3.0f}%' if value is not None else f'{name.upper()} 不可用'
			for name, value in usages.items() if name != 'cpu']
		rows = ['    '.join(cores[index:index + 4]) for index in range(0, len(cores), 4)]
		tip = f'CPU 占用：{usage:.0f}%' if usage is not None else 'CPU 占用：不可用'
		tip += f'\n平均频率：{cpu_frequency()}\nCPU 温度：{temp_text(cpu_temperature())}\n\n各逻辑核心占用\n' + '\n'.join(rows)
		return output(f"{ICONS['cpu']} {usage:.0f}%" if usage is not None else f"{ICONS['cpu']} —", tip, value=usage)


def memory():
	info = {}
	for line in read(PROC / 'meminfo').splitlines():
		key, value = line.split(':', 1)
		info[key] = int(value.split()[0]) * 1024
	total = info.get('MemTotal', 0)
	if not total or 'MemAvailable' not in info:
		return output(f"{ICONS['memory']} —", '内存信息不可用', 'unavailable')
	used = total - info['MemAvailable']
	swap_total = info.get('SwapTotal', 0)
	swap_used = swap_total - info.get('SwapFree', 0)
	tip = f'内存：{gb(used)} / {gb(total)} GB\n'
	tip += f'Swap：{gb(swap_used)} / {gb(swap_total)} GB' if swap_total else 'Swap：未启用'
	return output(f"{ICONS['memory']} {used / total * 100:.0f}%", tip, value=used / total * 100)


def gpu(stats, name):
	if stats['sleeping']:
		return output(f"{ICONS['gpu']} 休眠", f'{name}\n独显已休眠，暂停采样以避免唤醒', 'sleeping')
	usage = stats['usage']
	tip = f'{name}\nGPU 占用：' + (f'{usage:.0f}%' if usage is not None else '不可用')
	used, total = stats['used'], stats['total']
	tip += '\n显存：' + (f'{gb(used)} / {gb(total)} GB' if used is not None and total else '不可用')
	tip += f"\nGPU 温度：{temp_text(stats['temperature'])}"
	return output(f"{ICONS['gpu']} {usage:.0f}%" if usage is not None else f"{ICONS['gpu']} —", tip, value=usage)


def temperature(stats):
	cpu = cpu_temperature()
	tip = f'CPU 温度：{temp_text(cpu)}'
	if stats is not None:
		tip += '\nGPU 温度：' + ('休眠' if stats['sleeping'] else temp_text(stats['temperature']))
	return output(f"{ICONS['temperature']} {temp_text(cpu)}", tip, value=cpu)


def disk():
	# 仅查询根文件系统，不枚举挂载点，因此不统计 /mnt 下的其他硬盘。
	stats = os.statvfs('/')
	available = stats.f_bavail * stats.f_frsize
	total = stats.f_blocks * stats.f_frsize
	free = stats.f_bfree * stats.f_frsize
	state = 'critical' if available <= 10 * 1024 ** 3 else 'warning' if available <= 20 * 1024 ** 3 else 'normal'
	text = ICONS['disk'] + (f' {gb(available)} GB' if state != 'normal' else '')
	return output(text, f'根文件系统 /\n已用：{gb(total - free)} / {gb(total)} GB\n可用：{gb(available)} GB\n不统计 /mnt 下的挂载盘', state)


def physical_interfaces():
	return {path.name for path in (SYS / 'class/net').iterdir()
		if (path / 'device').exists() and read(path / 'operstate') == 'up'}


def network_interfaces(physical):
	# 只统计默认路由对应的物理接口，排除代理隧道、网桥等虚拟设备。
	interfaces = set()
	if not physical:
		return []
	for family in ('-4', '-6'):
		try:
			routes = json.loads(command(['ip', '-j', family, 'route', 'show', 'default']) or '[]')
		except json.JSONDecodeError:
			continue
		eligible = [route for route in routes if route.get('dev') in physical]
		if eligible:
			metric = min(route.get('metric', 0) for route in eligible)
			interfaces.update(route['dev'] for route in eligible if route.get('metric', 0) == metric)
	return sorted(interfaces)


class Network:
	def __init__(self, route_interval=15):
		self.previous = {}
		self.visible = {'rx': False, 'tx': False}
		self.quiet = {'rx': 0, 'tx': 0}
		self.physical = None
		self.interfaces = []
		self.routes_checked = 0
		self.route_interval = route_interval
		self.previous = self.counters()
		self.last = time.monotonic()

	def counters(self):
		current = {}
		physical = physical_interfaces()
		now = time.monotonic()
		if physical != self.physical or now - self.routes_checked >= self.route_interval:
			self.interfaces = network_interfaces(physical)
			self.physical, self.routes_checked = physical, now
		for interface in self.interfaces:
			values = [number(SYS / 'class/net' / interface / 'statistics' / f'{direction}_bytes') for direction in ('rx', 'tx')]
			if all(value is not None for value in values):
				current[interface] = values
		return current

	def sample(self):
		current = self.counters()
		now = time.monotonic()
		elapsed = max(now - self.last, 0.001)
		rates = [sum(max(0, values[index] - self.previous.get(name, values)[index]) for name, values in current.items()) / elapsed for index in (0, 1)]
		self.previous, self.last = current, now
		parts = []
		for direction, arrow, rate in zip(('rx', 'tx'), ('↓', '↑'), rates, strict=True):
			# 下载达到 1MB/s、上传达到 500KB/s 才显示。
			threshold = 1024 ** 2 if direction == 'rx' else 500 * 1024
			if rate >= threshold:
				self.visible[direction], self.quiet[direction] = True, 0
			else:
				self.quiet[direction] += 1
				if self.quiet[direction] >= 2 or not current:
					self.visible[direction] = False
			if self.visible[direction]:
				parts.append(f'{arrow} {size(rate)}/s')
		tip = f"接口：{', '.join(current) or '未连接'}\n下载：{size(rates[0])}/s\n上传：{size(rates[1])}/s"
		return output(' '.join(parts), tip)


class Alert:
	# 两级告警分别计时：负载在黄红之间变化也能正确进入黄色。
	def __init__(self, warning, critical):
		self.thresholds = {'warning': warning, 'critical': critical}
		self.active = {'warning': False, 'critical': False}
		self.pending = {'warning': None, 'critical': None}

	def update(self, value):
		if value is None:
			self.active = dict.fromkeys(self.active, False)
			self.pending = dict.fromkeys(self.pending)
			return 'normal'
		now = time.monotonic()
		for state, threshold in self.thresholds.items():
			above = value >= threshold
			if above == self.active[state]:
				self.pending[state] = None
			elif self.pending[state] is None:
				self.pending[state] = now
			elif now - self.pending[state] >= 6:
				self.active[state] = above
				self.pending[state] = None
		return 'critical' if self.active['critical'] else 'warning' if self.active['warning'] else 'normal'


# ====== 采样调度与快照写入 ======
INTERVALS = {
	'cpu': (2, 6), 'gpu': (2, 6), 'memory': (3, 10),
	'temperature': (3, 10), 'network': (5, 10), 'disk': (30, 60),
}


def sample_metric(sample, alert):
	try:
		result = sample()
	except (OSError, ValueError) as error:
		result = output('—', f'指标暂不可用：{error}', 'unavailable')
	value = result.pop('_value')
	if alert is not None:
		state = alert.update(value)
		if value is not None:
			result['class'] = state
	return result


def write_snapshot(path, snapshot):
	# 写完才替换，读端任何时候都只会拿到一份完整的 JSON。
	pending = tempfile.NamedTemporaryFile(mode='w', encoding='utf-8', dir=path.parent, delete=False)
	temporary = Path(pending.name)
	try:
		with pending:
			json.dump(snapshot, pending, ensure_ascii=False)
			pending.write('\n')
		os.replace(temporary, path)
	finally:
		temporary.unlink(missing_ok=True)


def link_snapshot(link, output_path):
	link.parent.mkdir(parents=True, exist_ok=True)
	with tempfile.TemporaryDirectory(dir=link.parent) as directory:
		temporary = Path(directory) / 'snapshot.json'
		temporary.symlink_to(output_path.absolute())
		os.replace(temporary, link)


def collect(args, intervals):
	# 每项保留自己的下次采样时间和告警状态，同一轮只读一次独显。
	alerts = {metric: Alert(*THRESHOLDS[metric]) for metric in intervals if metric in THRESHOLDS}
	include_gpu = not args.no_gpu and bool({'gpu', 'temperature'} & intervals.keys())
	device = gpu_device() if include_gpu else None
	name = None
	samplers = {'memory': memory, 'disk': disk}
	if 'network' in intervals:
		samplers['network'] = Network(60 if args.low_power else 15).sample
	if 'cpu' in intervals:
		samplers['cpu'] = Cpu().sample
	if 'cpu' in intervals or 'network' in intervals:
		time.sleep(0.2)

	snapshot = {}
	deadlines = dict.fromkeys(intervals, time.monotonic())
	while True:
		now = time.monotonic()
		due = [metric for metric, deadline in deadlines.items() if deadline <= now]
		for metric in due:
			if metric in samplers:
				snapshot[metric] = sample_metric(samplers[metric], alerts.get(metric))

		# 先结算 CPU 和网络的短基线，独显查询可能需要更久。
		if 'gpu' in due or 'temperature' in due:
			stats = gpu_stats(device) if include_gpu or 'gpu' in due else None
			if 'gpu' in due:
				if device is not None and not stats['sleeping'] and name is None:
					name = gpu_name(device)
				snapshot['gpu'] = sample_metric(lambda stats=stats, name=name: gpu(stats, name or 'GPU'), alerts['gpu'])
			if 'temperature' in due:
				snapshot['temperature'] = sample_metric(lambda stats=stats: temperature(stats), alerts['temperature'])

		if args.output is None:
			print(json.dumps(snapshot[args.mode], ensure_ascii=False))
		else:
			write_snapshot(args.output, snapshot)
		if args.once:
			return

		# 跳过慢查询错过的采样点，其余指标仍按各自的节奏运行。
		now = time.monotonic()
		for metric in due:
			interval = intervals[metric]
			deadlines[metric] += (int((now - deadlines[metric]) // interval) + 1) * interval
		next_due = min(deadlines.values())
		time.sleep(max(0.1, next_due - now))


def main():
	parser = argparse.ArgumentParser()
	parser.add_argument('mode', choices=('daemon', *INTERVALS))
	parser.add_argument('--output', type=Path)
	parser.add_argument('--link', type=Path)
	parser.add_argument('--no-gpu', action='store_true')
	parser.add_argument('--low-power', action='store_true')
	parser.add_argument('--once', action='store_true')
	args = parser.parse_args()

	if args.mode == 'daemon':
		if args.output is None:
			parser.error('daemon 需要 --output')
		if args.link is not None and args.link.absolute() == args.output.absolute():
			parser.error('--link 和 --output 必须使用不同路径')
		args.output.parent.mkdir(parents=True, exist_ok=True)
		if args.link is not None:
			link_snapshot(args.link, args.output)
		metrics = [metric for metric in INTERVALS if metric != 'gpu' or not args.no_gpu]
	else:
		if not args.once or args.output is not None or args.link is not None:
			parser.error('单指标调试使用 --once，--output 和 --link 仅用于 daemon')
		metrics = [args.mode]
	collect(args, {metric: INTERVALS[metric][args.low_power] for metric in metrics})


if __name__ == '__main__':
	try:
		main()
	except (BrokenPipeError, KeyboardInterrupt):
		pass
