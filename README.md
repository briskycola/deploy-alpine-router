# Alpine Linux Router Deployment Script
This repository contains a shell script that turns an Alpine Linux system into a fully functional router using modern Linux networking tools.
The script automates:
- Network interface configuration
- Firewall and NAT setup
- DNS and DHCP services

It is intended for home labs, learning environments, and lightweight router deployments.
<p align="center">
  <img src=".images/1.jpg" alt="Router front" width="300">
  <img src=".images/2.jpg" alt="Router rear" width="300">
</p>

## Features
- WAN to LAN routing with NAT
- Stateful firewall using `nftables`
- DNS and DHCP using `dnsmasq`
- Supports multiple LAN interfaces via Linux bridging
- Minimal package footprint
- Interactive interface selection

## Software Used
- **Alpine Linux** - OS
- **nftables** – firewall and NAT
- **dnsmasq** – DNS and DHCP
- **bridge** – LAN interface bridging

## Network Design

### WAN Interface
- Receives an IP address via DHCP
- Connects to the public internet

### LAN Interface (`br0`)
- Static IP address: `10.0.0.1/24`
- One or more physical interfaces bridged together
- Provides DHCP addresses to clients in the range `10.0.0.100` to `10.0.0.200`

### DNS
- Clients are assigned `9.9.9.9` as their DNS server by default

## Prerequisites
- A working Alpine Linux installation
- Root access
- At least two network interfaces:
  - One WAN interface
  - One or more LAN interfaces

### Hardware Notes
- Systems with a single Ethernet port should be upgraded with a PCIe NIC
- Multi-port NICs are supported, however, you will need to specify all interfaces from the NIC seperated with spaces when prompted for the LAN interface
- A network switch may be required to connect multiple LAN devices

## Usage
Clone the repository:
```bash
apk add git
git clone https://github.com/briskycola/deploy-alpine-router.git
cd deploy-alpine-router
./deploy-alpine-router.sh
```
