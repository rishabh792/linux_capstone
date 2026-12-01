#!/bin/bash

LOG_DIR="$HOME/LinuxToolkitLogs"
LOG_FILE="$LOG_DIR/toolkit.log"
BACKUP_DIR="$HOME/LinuxToolkitBackups"

mkdir -p "$LOG_DIR" "$BACKUP_DIR"

echo ""
echo "============================================"
echo "Linux Toolkit"
echo "============================================"
echo ""

formatting() {
	echo ""
	echo "=========== $1 ============="
	echo ""
}

write_log() {
	echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" >> "$LOG_FILE"
}

press_enter() {
	echo ""
	read -r -p "Press Enter to continue..."
}

system_info() {
	formatting "System Information"

	local os_name="Unknown"
	if [ -r /etc/os-release ]; then
		os_name="$(. /etc/os-release && echo "$PRETTY_NAME")"
	fi

	printf "%-20s : %20s\n" "Hostname" "$(hostname)"
	printf "%-20s : %20s\n" "Operating System" "$os_name"
	printf "%-20s : %20s\n" "Kernel Version" "$(uname -r)"
	printf "%-20s : %20s\n" "Architecture" "$(uname -m)"
	printf "%-20s : %20s\n" "System Uptime" "$(uptime -p)"
	printf "%-20s : %20s\n" "Current User" "$(whoami)"
	printf "%-20s : %20s\n" "Date" "$(date)"
	write_log "Viewed system information"
	press_enter
}

cpu_mem_monitoring() {
	formatting "CPU & Memory Monitoring"

	printf "%-20s : %s\n" "CPU Load" "$(uptime | sed 's/^.*load average: //')"
	printf "\n%-20s\n" "Memory Usage"
	free -h

	printf "\n%-20s\n" "Top Processes"
	top -b -n 1 | sed -n '1,12p'
	write_log "Viewed CPU and memory usage"
	press_enter
}

disk_management() {
	formatting "Disk Management"

	echo "1. Show disk usage"
	echo "2. Show mounted partitions"
	echo "3. Check directory size"
	echo "4. Check disk usage warning"
	echo "5. Return"
	read -r -p "Enter choice: " choice

	case "$choice" in
		1)
			df -h
			;;
		2)
			df -hT
			lsblk
			;;
		3)
			read -r -p "Enter directory path: " directory
			directory="${directory:-$HOME}"
			directory="${directory/#\~/$HOME}"
			if [ -d "$directory" ]; then
				du -sh "$directory"
			else
				echo "Error: Directory not found: $directory"
			fi
			;;
		4)
			df -hP / | awk 'NR>1 {print "Disk usage for /: " $5}'
			local usage
			usage="$(df -P / | awk 'NR==2 {gsub("%","",$5); print $5}')"
			if [ -n "$usage" ] && [ "$usage" -ge 80 ]; then
				echo "WARNING: Disk usage is above 80%."
				write_log "Disk usage warning: ${usage}%"
			else
				echo "Disk usage is below the 80% threshold."
			fi
			;;
		5)
			return
			;;
		*)
			echo "Invalid choice."
			;;
	esac
	write_log "Used disk management"
	press_enter
}

process_management() {
	formatting "Process Management"

	echo "1. View all processes"
	echo "2. Search for a process"
	echo "3. Kill a process"
	echo "4. Return"
	read -r -p "Enter choice: " choice

	case "$choice" in
		1)
			ps aux
			;;
		2)
			read -r -p "Enter process name: " process_name
			if [ -n "$process_name" ]; then
				pgrep -a "$process_name"
			else
				echo "Process name cannot be empty."
			fi
			;;
		3)
			read -r -p "Enter PID: " pid
			if [[ "$pid" =~ ^[0-9]+$ ]]; then
				if kill -0 "$pid" 2>/dev/null; then
					read -r -p "Kill PID $pid? (y/n): " confirm
					if [[ "$confirm" == "y" || "$confirm" == "Y" ]]; then
						kill "$pid" && echo "Process $pid terminated."
						write_log "Terminated process PID $pid"
					else
						echo "Operation cancelled."
					fi
				else
					echo "No process found with PID $pid."
				fi
			else
				echo "Invalid PID."
			fi
			;;
		4)
			return
			;;
		*)
			echo "Invalid choice."
			;;
	esac
	press_enter
}

user_management() {
	formatting "User Management"

	echo "1. Show logged-in users"
	echo "2. Show current user"
	echo "3. Show user ID and groups"
	echo "4. List system users"
	echo "5. Return"
	read -r -p "Enter choice: " choice

	case "$choice" in
		1)
			who
			;;
		2)
			whoami
			;;
		3)
			id
			;;
		4)
			getent passwd | cut -d: -f1
			;;
		5)
			return
			;;
		*)
			echo "Invalid choice."
			;;
	esac
	write_log "Used user management"
	press_enter
}

network_monitoring() {
	formatting "Network Monitoring"

	echo "1. Show IP addresses"
	echo "2. Show network interfaces"
	echo "3. Check connectivity"
	echo "4. Show listening ports"
	echo "5. Return"
	read -r -p "Enter choice: " choice

	case "$choice" in
		1)
			ip -brief address 2>/dev/null || hostname -I
			;;
		2)
			ip link
			ip route
			;;
		3)
			if ping -c 1 -W 2 8.8.8.8 >/dev/null 2>&1; then
				echo "Internet connection available"
			else
				echo "Internet connection unavailable"
			fi
			;;
		4)
			ss -tuln 2>/dev/null || netstat -tuln 2>/dev/null
			;;
		5)
			return
			;;
		*)
			echo "Invalid choice."
			;;
	esac
	write_log "Used network monitoring"
	press_enter
}

service_management() {
	formatting "Service Management"

	echo "1. List services"
	echo "2. Check service status"
	echo "3. Start a service"
	echo "4. Stop a service"
	echo "5. Restart a service"
	echo "6. Return"
	read -r -p "Enter choice: " choice

	case "$choice" in
		1)
			systemctl list-units --type=service --all --no-pager
			;;
		2|3|4|5)
			read -r -p "Enter service name (for example ssh): " service
			if [ -z "$service" ]; then
				echo "Service name cannot be empty."
			else
				case "$choice" in
					2) systemctl status "$service" --no-pager ;;
					3) sudo systemctl start "$service" && echo "Service $service started." ;;
					4) sudo systemctl stop "$service" && echo "Service $service stopped." ;;
					5) sudo systemctl restart "$service" && echo "Service $service restarted." ;;
				esac
				write_log "Used service management for $service"
			fi
			;;
		6)
			return
			;;
		*)
			echo "Invalid choice."
			;;
	esac
	press_enter
}

system_logs() {
	formatting "Log Monitoring"

	echo "1. Show latest 50 log entries"
	echo "2. Show system errors"
	echo "3. Show current boot logs"
	echo "4. Follow logs live"
	echo "5. Return"
	read -r -p "Enter choice: " choice

	case "$choice" in
		1)
			journalctl -n 50 --no-pager 2>/dev/null
			;;
		2)
			journalctl -p err -n 50 --no-pager 2>/dev/null
			;;
		3)
			journalctl -b --no-pager 2>/dev/null
			;;
		4)
			journalctl -f
			;;
		5)
			return
			;;
		*)
			echo "Invalid choice."
			;;
	esac
	write_log "Used system log monitoring"
	press_enter
}

backup_utility() {
	formatting "Backup Utility"

	read -r -p "Enter source directory: " source
	source="${source:-$HOME}"
	source="${source/#\~/$HOME}"

	if [ ! -d "$source" ]; then
		echo "Error: Directory not found: $source"
		press_enter
		return
	fi

	timestamp="$(date '+%Y%m%d_%H%M%S')"
	name="$(basename "$source")"
	backup_file="$BACKUP_DIR/${name}_${timestamp}.tar.gz"

	if tar -czf "$backup_file" -C "$(dirname "$source")" "$name" 2>/dev/null; then
		echo "Backup created: $backup_file"
		write_log "Created backup: $backup_file"
	else
		echo "Error: Backup could not be created."
		write_log "Backup failed for $source"
	fi
	press_enter
}

security_checks() {
	formatting "Security Check"

	echo "1. Check world-writable files"
	echo "2. Show login history"
	echo "3. Show listening ports"
	echo "4. Check file permissions"
	echo "5. Return"
	read -r -p "Enter choice: " choice

	case "$choice" in
		1)
			read -r -p "Enter directory to scan: " directory
			directory="${directory:-$HOME}"
			directory="${directory/#\~/$HOME}"
			if [ -d "$directory" ]; then
				find "$directory" -xdev -type f -perm -0002 -ls 2>/dev/null
			else
				echo "Error: Directory not found: $directory"
			fi
			;;
		2)
			last -n 20
			echo ""
			echo "Failed login records:"
			lastb -n 20 2>/dev/null || echo "Failed login records are unavailable."
			;;
		3)
			ss -tuln 2>/dev/null || netstat -tuln 2>/dev/null
			;;
		4)
			read -r -p "Enter file or directory path: " path
			path="${path/#\~/$HOME}"
			if [ -e "$path" ]; then
				ls -l "$path"
			else
				echo "Error: Path not found: $path"
			fi
			;;
		5)
			return
			;;
		*)
			echo "Invalid choice."
			;;
	esac
	write_log "Used security checks"
	press_enter
}

main_menu() {
	while true; do
		echo ""
		echo "============================================"
		echo "       Linux Administration Toolkit"
		echo "============================================"
		echo "1. System Information"
		echo "2. CPU & Memory Monitoring"
		echo "3. Disk Management"
		echo "4. Process Management"
		echo "5. User Management"
		echo "6. Network Monitoring"
		echo "7. Service Management"
		echo "8. System Logs"
		echo "9. Backup Utility"
		echo "10. Security Checks"
		echo "11. Exit"
		echo ""
		read -r -p "Enter your choice: " choice

		case "$choice" in
			1) system_info ;;
			2) cpu_mem_monitoring ;;
			3) disk_management ;;
			4) process_management ;;
			5) user_management ;;
			6) network_monitoring ;;
			7) service_management ;;
			8) system_logs ;;
			9) backup_utility ;;
			10) security_checks ;;
			11)
				echo "Thank you for using Linux Toolkit."
				write_log "Toolkit exited"
				exit 0
				;;
			*)
				echo "Invalid choice. Please enter a number from 1 to 11."
				;;
		esac
	done
}

main_menu
