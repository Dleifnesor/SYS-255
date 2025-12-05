# Proxmox VM Cloning Web Interface

A web-based interface for quickly cloning Proxmox virtual machine templates. This tool provides a simple, user-friendly dashboard for system administrators to rapidly deploy VMs from pre-configured templates.

## Features

- 🖥️ **Web-based Interface** - Clone VMs through an intuitive web dashboard
- 🔒 **Security-focused** - Input validation, command sanitization, and sudo restrictions
- ⚡ **Fast Deployment** - Clone VMs in seconds with pre-configured templates
- 📊 **Real-time VM List** - Live display of all VMs with auto-refresh
- 🎯 **Template Support** - Pre-configured for common VM types
- ✅ **Full or Linked Clones** - Choose between independent or linked copies
- 🚀 **Auto-start Option** - Optionally start VMs immediately after cloning

## Available Templates

| VM ID | Template Name | Purpose |
|-------|---------------|---------|
| 100 | Windows 11 | General purpose desktop workstation |
| 101 | Kali Linux | Penetration testing and security tools |
| 102 | Rocky Linux | Enterprise Linux server |
| 150 | Windows Server 2025 | Domain controller / server roles |
| 200 | VyOS | Network routing and firewall |

## Prerequisites

- Proxmox VE 8.x (or compatible version)
- Root or sudo access to Proxmox host
- Template VMs configured (IDs: 100, 101, 102, 150, 200)
- Apache2 or Nginx web server
- PHP 8.x with CLI support

## Installation

### Quick Install

Run the installation script as root:

```bash
chmod +x install.sh
sudo ./install.sh
```

### Manual Installation

#### 1. Install Dependencies

```bash
apt update
apt install -y apache2 php php-cli libapache2-mod-php
```

#### 2. Configure Sudoers

Allow www-data to execute qm commands without password:

```bash
visudo
```

Add this line:

```
www-data ALL=(root) NOPASSWD: /usr/sbin/qm
```

#### 3. Deploy Web Files

```bash
# Copy files to web root
cp index.html clone.php style.css script.js /var/www/html/

# Set permissions
chown -R www-data:www-data /var/www/html/
chmod -R 755 /var/www/html/
```

#### 4. Configure Firewall

```bash
ufw allow 80/tcp
ufw allow 443/tcp
ufw reload
```

#### 5. Enable and Start Apache

```bash
systemctl enable apache2
systemctl start apache2
```

#### 6. Prepare Template VMs

Convert VMs to templates (if not already):

```bash
qm template 100
qm template 101
qm template 102
qm template 150
qm template 200
```

## Usage

### Cloning a VM

1. Open web browser and navigate to `http://<proxmox-ip>`
2. Select a template from the dropdown menu
3. Enter a new unique VM ID (recommended: 201-999)
4. Optionally provide a custom VM name
5. Choose Full Clone (recommended) or Linked Clone
6. Optionally enable "Start VM after cloning"
7. Click "Clone VM"
8. Monitor the output for completion

### Command Line Equivalent

The web interface executes commands equivalent to:

```bash
# Full clone with custom name
qm clone 100 301 --name web-server-01 --full

# Start the cloned VM
qm start 301
```

## Configuration

### Customizing Template List

Edit `clone.php` and modify the `$allowed_templates` array:

```php
$allowed_templates = [100, 101, 102, 150, 200, 210]; // Add custom templates
```

Update `index.html` dropdown to match:

```html
<option value="210">VM 210 - Custom Template</option>
```

### Changing VM ID Range

The default safe range for clones is 201-999. To modify:

1. Edit validation in `clone.php`:
   ```php
   if ($newid < 201 || $newid > 9999) {
   ```

2. Update JavaScript validation in `script.js`

### Adding Storage Options

To add specific storage pools, modify the storage dropdown in `index.html`:

```html
<select id="storage" name="storage">
    <option value="">Default Storage</option>
    <option value="local-lvm">local-lvm</option>
    <option value="local-zfs">local-zfs</option>
    <option value="ceph-storage">ceph-storage</option>
</select>
```

## Security Considerations

⚠️ **Important Security Notes:**

1. **Authentication**: This basic implementation does not include authentication. For production:
   - Implement Apache Basic Auth
   - Use session-based authentication
   - Configure HTTPS with SSL certificates

2. **Access Control**: 
   - Restrict access by IP using Apache configuration
   - Use firewall rules to limit access
   - Monitor Apache access logs

3. **Sudo Permissions**:
   - Only grant www-data access to specific qm commands
   - Consider using a dedicated service account
   - Regularly audit sudo logs

4. **Input Validation**:
   - All inputs are sanitized in PHP
   - Template IDs are whitelisted
   - VM IDs are validated for range and format

### Adding HTTP Basic Authentication

Edit Apache configuration:

```bash
nano /etc/apache2/sites-available/000-default.conf
```

Add inside `<VirtualHost>`:

```apache
<Directory "/var/www/html">
    AuthType Basic
    AuthName "Proxmox VM Cloning"
    AuthUserFile /etc/apache2/.htpasswd
    Require valid-user
</Directory>
```

Create password file:

```bash
htpasswd -c /etc/apache2/.htpasswd admin
systemctl restart apache2
```

### Enabling HTTPS

```bash
# Install certbot
apt install certbot python3-certbot-apache

# Get certificate
certbot --apache -d your-domain.com

# Auto-renewal
systemctl enable certbot.timer
```

## Troubleshooting

### Permission Denied Errors

**Symptom**: "Permission denied" when trying to clone

**Solution**:
```bash
# Check sudoers configuration
sudo visudo -c

# Verify www-data can run qm
sudo -u www-data sudo /usr/sbin/qm list
```

### VM ID Already Exists

**Symptom**: "VM ID already exists" error

**Solution**:
```bash
# List all VMs to check IDs
qm list

# Use a different, unused VM ID
```

### Clone Operation Fails

**Symptom**: Clone starts but fails during operation

**Solution**:
```bash
# Check Proxmox logs
journalctl -u pve-cluster -f

# Verify storage has space
pvesm status

# Check template integrity
qm config <template-id>
```

### Web Page Not Loading

**Symptom**: Cannot access web interface

**Solution**:
```bash
# Check Apache status
systemctl status apache2

# Check Apache error logs
tail -f /var/log/apache2/error.log

# Verify firewall rules
ufw status
```

### PHP Execution Issues

**Symptom**: PHP code displays as text or doesn't execute

**Solution**:
```bash
# Ensure PHP module is enabled
a2enmod php8.2  # Adjust version as needed
systemctl restart apache2

# Verify PHP is installed
php -v
```

## Maintenance

### Regular Tasks

- **Update Templates**: Keep template VMs updated with latest patches
- **Monitor Logs**: Review Apache logs regularly
  ```bash
  tail -f /var/log/apache2/access.log
  ```
- **Disk Space**: Monitor storage pool usage
  ```bash
  pvesm status
  ```
- **Clean Old Clones**: Remove unused cloned VMs
  ```bash
  qm destroy <vmid>
  ```

### Backup Strategy

Backup template VMs regularly:

```bash
# Using Proxmox backup
qm backup 100 --storage <backup-storage>
```

## Advanced Features

### Automated Network Configuration

Modify `clone.php` to automatically configure networking:

```php
// After successful clone
$result = execute_qm_command("set {$newid} --ipconfig0 ip=dhcp");
```

### Resource Allocation

Auto-configure CPU and RAM:

```php
// Set 4 cores and 8GB RAM
$result = execute_qm_command("set {$newid} --cores 4 --memory 8192");
```

### Batch Cloning

Create multiple VMs at once by adding batch functionality:

```php
for ($i = $start_id; $i <= $end_id; $i++) {
    execute_qm_command("clone {$template} {$i} --full");
}
```

## API Integration

For automation and scripting, you can call the clone.php directly:

```bash
curl -X POST http://proxmox-ip/clone.php \
  -d "template=100" \
  -d "newid=301" \
  -d "name=web-server-01" \
  -d "fullClone=1"
```

## Logs and Monitoring

### Application Logs

Monitor PHP execution:
```bash
tail -f /var/log/apache2/error.log
```

### Proxmox Logs

Monitor VM operations:
```bash
journalctl -u pveproxy -f
journalctl -u pvedaemon -f
```

### Access Logs

Track usage:
```bash
tail -f /var/log/apache2/access.log | grep clone.php
```

## Common Proxmox Commands

```bash
# List all VMs
qm list

# Show VM configuration
qm config <vmid>

# Start a VM
qm start <vmid>

# Stop a VM
qm stop <vmid>

# Delete a VM
qm destroy <vmid>

# Modify VM settings
qm set <vmid> --cores 4 --memory 8192

# Resize disk
qm resize <vmid> scsi0 +20G

# Create snapshot
qm snapshot <vmid> <snapshot-name>
```

## Contributing

Contributions welcome! Please:

1. Test changes thoroughly in a lab environment
2. Follow existing code style
3. Document any new features
4. Consider security implications

## License

MIT License - Use at your own risk in production environments.

## Support

For issues and questions:
- Check Proxmox documentation: https://pve.proxmox.com/wiki/
- Review Apache/PHP logs
- Verify Proxmox cluster health
- Test commands manually via CLI first

## Changelog

### Version 1.0
- Initial release
- Support for 5 template types
- Full and linked clone support
- Real-time VM list
- Basic security features
- Auto-start option

## Acknowledgments

Built for Proxmox VE environments to streamline VM deployment workflows.
