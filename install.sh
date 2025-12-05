#!/bin/bash

###############################################################################
# Proxmox VM Cloning Web Interface - Installation Script
# 
# This script automates the installation and configuration of the web-based
# VM cloning interface for Proxmox VE environments.
#
# Usage: sudo ./install.sh
###############################################################################

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration variables
WEB_ROOT="/var/www/html"
BACKUP_DIR="/root/proxmox-clone-backup-$(date +%Y%m%d-%H%M%S)"
REQUIRED_VMS=(100 101 102 150 200)

###############################################################################
# Helper Functions
###############################################################################

print_header() {
    echo -e "${BLUE}"
    echo "========================================================================"
    echo "  Proxmox VM Cloning Web Interface - Installer"
    echo "========================================================================"
    echo -e "${NC}"
}

print_success() {
    echo -e "${GREEN}[✓]${NC} $1"
}

print_error() {
    echo -e "${RED}[✗]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[!]${NC} $1"
}

print_info() {
    echo -e "${BLUE}[i]${NC} $1"
}

check_root() {
    if [[ $EUID -ne 0 ]]; then
        print_error "This script must be run as root"
        echo "Please run: sudo $0"
        exit 1
    fi
    print_success "Running as root"
}

check_proxmox() {
    if ! command -v qm &> /dev/null; then
        print_error "Proxmox 'qm' command not found"
        print_error "This script must be run on a Proxmox VE host"
        exit 1
    fi
    print_success "Proxmox environment detected"
}

###############################################################################
# Installation Functions
###############################################################################

backup_existing() {
    print_info "Checking for existing installation..."
    
    if [ -f "$WEB_ROOT/clone.php" ]; then
        print_warning "Existing installation found"
        mkdir -p "$BACKUP_DIR"
        
        if [ -f "$WEB_ROOT/clone.php" ]; then
            cp "$WEB_ROOT/clone.php" "$BACKUP_DIR/" 2>/dev/null || true
        fi
        if [ -f "$WEB_ROOT/index.html" ]; then
            cp "$WEB_ROOT/index.html" "$BACKUP_DIR/" 2>/dev/null || true
        fi
        if [ -f "$WEB_ROOT/style.css" ]; then
            cp "$WEB_ROOT/style.css" "$BACKUP_DIR/" 2>/dev/null || true
        fi
        if [ -f "$WEB_ROOT/script.js" ]; then
            cp "$WEB_ROOT/script.js" "$BACKUP_DIR/" 2>/dev/null || true
        fi
        
        print_success "Backup created at: $BACKUP_DIR"
    fi
}

install_dependencies() {
    print_info "Installing required packages..."
    
    apt-get update -qq
    
    # Check if Apache is already installed
    if ! command -v apache2 &> /dev/null; then
        print_info "Installing Apache2..."
        apt-get install -y apache2
    else
        print_success "Apache2 already installed"
    fi
    
    # Check if PHP is already installed
    if ! command -v php &> /dev/null; then
        print_info "Installing PHP..."
        apt-get install -y php php-cli libapache2-mod-php
    else
        print_success "PHP already installed"
    fi
    
    print_success "Dependencies installed"
}

configure_sudoers() {
    print_info "Configuring sudoers for www-data..."
    
    SUDOERS_FILE="/etc/sudoers.d/proxmox-clone"
    SUDOERS_LINE="www-data ALL=(root) NOPASSWD: /usr/sbin/qm"
    
    if grep -q "www-data.*qm" /etc/sudoers.d/* 2>/dev/null || grep -q "www-data.*qm" /etc/sudoers 2>/dev/null; then
        print_warning "Sudoers entry already exists"
    else
        echo "$SUDOERS_LINE" > "$SUDOERS_FILE"
        chmod 440 "$SUDOERS_FILE"
        visudo -c -f "$SUDOERS_FILE"
        
        if [ $? -eq 0 ]; then
            print_success "Sudoers configured"
        else
            print_error "Sudoers configuration failed"
            rm -f "$SUDOERS_FILE"
            exit 1
        fi
    fi
}

deploy_files() {
    print_info "Deploying web interface files..."
    
    # Check if files exist in current directory
    if [ ! -f "index.html" ] || [ ! -f "clone.php" ]; then
        print_error "Web interface files not found in current directory"
        print_error "Please ensure index.html, clone.php, style.css, and script.js are present"
        exit 1
    fi
    
    # Copy files
    cp index.html "$WEB_ROOT/"
    cp clone.php "$WEB_ROOT/"
    cp style.css "$WEB_ROOT/"
    cp script.js "$WEB_ROOT/"
    
    # Set permissions
    chown -R www-data:www-data "$WEB_ROOT"
    chmod -R 755 "$WEB_ROOT"
    chmod 644 "$WEB_ROOT"/*.html "$WEB_ROOT"/*.php "$WEB_ROOT"/*.css "$WEB_ROOT"/*.js
    
    print_success "Files deployed to $WEB_ROOT"
}

configure_firewall() {
    print_info "Configuring firewall..."
    
    if command -v ufw &> /dev/null; then
        ufw allow 80/tcp >/dev/null 2>&1 || true
        ufw allow 443/tcp >/dev/null 2>&1 || true
        print_success "Firewall rules added (UFW)"
    elif command -v firewall-cmd &> /dev/null; then
        firewall-cmd --permanent --add-service=http >/dev/null 2>&1 || true
        firewall-cmd --permanent --add-service=https >/dev/null 2>&1 || true
        firewall-cmd --reload >/dev/null 2>&1 || true
        print_success "Firewall rules added (firewalld)"
    else
        print_warning "No firewall detected, skipping firewall configuration"
    fi
}

enable_services() {
    print_info "Enabling and starting services..."
    
    systemctl enable apache2 >/dev/null 2>&1
    systemctl restart apache2
    
    if systemctl is-active --quiet apache2; then
        print_success "Apache2 is running"
    else
        print_error "Apache2 failed to start"
        print_error "Check logs: journalctl -u apache2 -n 50"
        exit 1
    fi
}

check_templates() {
    print_info "Checking for template VMs..."
    
    vm_list=$(qm list 2>/dev/null | tail -n +2)
    
    for vmid in "${REQUIRED_VMS[@]}"; do
        if echo "$vm_list" | grep -q "^\s*$vmid\s"; then
            print_success "VM $vmid exists"
        else
            print_warning "VM $vmid not found (you may need to create it)"
        fi
    done
}

test_installation() {
    print_info "Testing installation..."
    
    # Test sudo access
    if sudo -u www-data sudo /usr/sbin/qm list >/dev/null 2>&1; then
        print_success "www-data can execute qm commands"
    else
        print_error "www-data cannot execute qm commands"
        print_error "Check sudoers configuration"
        return 1
    fi
    
    # Test web server
    if curl -s -o /dev/null -w "%{http_code}" http://localhost/ | grep -q "200"; then
        print_success "Web server responding"
    else
        print_warning "Web server may not be accessible"
    fi
    
    # Test PHP
    if php -v >/dev/null 2>&1; then
        print_success "PHP is functional"
    else
        print_error "PHP test failed"
        return 1
    fi
}

print_completion() {
    echo ""
    echo -e "${GREEN}"
    echo "========================================================================"
    echo "  Installation Complete!"
    echo "========================================================================"
    echo -e "${NC}"
    echo ""
    echo "Access the web interface at:"
    echo -e "  ${BLUE}http://$(hostname -I | awk '{print $1}')/${NC}"
    echo ""
    echo "Next steps:"
    echo "  1. Configure your template VMs (IDs: 100, 101, 102, 150, 200)"
    echo "  2. Test the cloning interface in your browser"
    echo "  3. Consider adding authentication (see README.md)"
    echo "  4. Configure HTTPS for production use"
    echo ""
    
    if [ -d "$BACKUP_DIR" ]; then
        echo "Previous installation backed up to:"
        echo "  $BACKUP_DIR"
        echo ""
    fi
    
    echo "Documentation: README.md"
    echo "Troubleshooting: Check /var/log/apache2/error.log"
    echo ""
}

###############################################################################
# Main Installation Process
###############################################################################

main() {
    print_header
    
    check_root
    check_proxmox
    
    echo ""
    print_warning "This will install the Proxmox VM Cloning Web Interface"
    read -p "Continue? (y/N) " -n 1 -r
    echo ""
    
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_info "Installation cancelled"
        exit 0
    fi
    
    echo ""
    backup_existing
    install_dependencies
    configure_sudoers
    deploy_files
    configure_firewall
    enable_services
    check_templates
    
    echo ""
    test_installation
    
    print_completion
}

# Run main installation
main "$@"
