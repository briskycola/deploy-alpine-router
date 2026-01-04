#!/bin/sh

# Check if the user is root
if [ $USER != "root" ]; then
    echo "You must run this script as root"
    exit 1
fi

# Prompt user to select their LAN and WAN interface
echo "To complete the router setup, you will need to specify a"
echo "WAN interface and a LAN interface(s)."
echo
echo "The WAN interface will connect to the public internet."
echo "The LAN interface(s) will be used for your local devices to connect to the router."
echo
echo "Note: If you are planning to use more than one LAN interface (ex: multiple ports on NIC),"
echo "You will need to put spaces in between the interfaces like this: 'eth0 eth1'"
echo

echo "List of interfaces: "
ls /sys/class/net ; echo
read -p "Select your WAN interface: " WAN_IF
read -p "Select your LAN interface(s): " LAN_IFS

# Validate that each of the LAN
# interfaces selected are valid
for IF in $LAN_IFS; do
    # Check if the interface is in the system
    ls /sys/class/net/$IF > /dev/null 2>&1

    # If 'ls' did not exit with 0, the interface doesn't exist.
    if [ $? -ne 0 ]; then
        echo "$IF is not a valid interface"
        exit 2
    fi

    # Check if the user put both a WAN and LAN interface
    if [ "$IF" = "$WAN_IF" ]; then
        echo "$IF cannot be both WAN and LAN"
        exit 3
    fi

    # Check if the user put the loopback interface
    if [ "$IF" = "lo" ]; then
        echo "Cannot use loopback interface"
        exit 4
    fi
done
LAN_IF=br0

# Update Alpine repositories
apk update

# Install necessary packages
apk add nftables dnsmasq bridge

# Enable IP Forwarding
cat << EOF > /etc/sysctl.conf
net.ipv4.ip_forward = 1
EOF

# Configure interfaces
cat << EOF > /etc/network/interfaces
auto lo
iface lo inet loopback

auto $WAN_IF
iface $WAN_IF inet dhcp

auto $LAN_IF
iface $LAN_IF inet static
        bridge-ports $LAN_IFS
        bridge-stp 0
        address 10.0.0.1
        netmask 24
EOF

# Configure Firewall/NAT
cat << EOF > /etc/nftables.nft
#!/usr/sbin/nft -f

flush ruleset

define LOOP_IF   = lo
define WAN_IF    = $WAN_IF
define LAN_IF    = $LAN_IF
define LOOP_IP   = 127.0.0.1/8
define LAN_IP    = 10.0.0.0/24

table inet filter {
    chain input {
        type filter hook input priority 0; policy drop;

        # Allow all traffic from loopback device
        iifname \$LOOP_IF ip saddr \$LOOP_IP accept

        # Allow SSH and DNS connections to the router from LAN devices
        iifname \$LAN_IF ip saddr \$LAN_IP tcp dport { 22, 53 } accept
        iifname \$LAN_IF ip saddr \$LAN_IP udp dport { 53 } accept

        # Allow DHCP connections to the router from LAN devices
        iifname \$LAN_IF udp dport { 67 } accept

        # Accept response traffic
        ct state established,related accept

    }

    chain forward {
        type filter hook forward priority 0; policy drop;

        # Forward traffic from LAN devices to WAN
        iifname \$LAN_IF oifname \$WAN_IF ip saddr \$LAN_IP accept

        # Accept response traffic
        ct state established,related accept
    }

    chain output {
        type filter hook output priority 0; policy accept;
    }
}

table inet nat {
    chain prerouting {
        type nat hook prerouting priority 0; policy accept;
    }

    chain postrouting {
        type nat hook postrouting priority 0; policy accept;

        # Masquerade traffic from LAN devices
        oifname \$WAN_IF masquerade
    }
}
EOF

# Configure DNS/DHCP
cat << EOF > /etc/dnsmasq.d/dnsmasq.conf
interface=$LAN_IF

# IPv4
dhcp-range=10.0.0.100,10.0.0.200,12h
dhcp-option=option:router,10.0.0.1
dhcp-option=option:dns-server,9.9.9.9
EOF

# Configure services
rc-update add nftables
rc-update add dnsmasq
