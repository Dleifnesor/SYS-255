# Quick Start Guide - Proxmox VM Cloning Web Interface

## 🚀 Fast Installation (5 Minutes)

### Step 1: Download Files
```bash
# On your Proxmox host
cd /tmp
# Copy all files to this directory
```

### Step 2: Run Installer
```bash
chmod +x install.sh
sudo ./install.sh
```

### Step 3: Access Interface
Open browser: `http://<your-proxmox-ip>/`

That's it! The interface is now ready to use.

---

## 📋 Pre-Installation Checklist

Before running the installer, ensure:

- [ ] You have root/sudo access on Proxmox host
- [ ] Apache/Nginx and PHP are installed (or will be installed by script)
- [ ] Template VMs exist with IDs: 100, 101, 102, 150, 200
- [ ] Firewall allows HTTP (port 80) traffic
- [ ] You have at least 10GB free storage space

---

## 🎯 Convert Existing VMs to Templates

If your VMs are not templates yet:

```bash
# Convert VMs to templates
qm template 100  # Windows 11
qm template 101  # Kali Linux
qm template 102  # Rocky Linux
qm template 150  # Windows Server 2025
qm template 200  # VyOS

# Verify templates
qm list
```

---

## 🔒 Post-Installation Security (Recommended)

### Add Basic Authentication
```bash
# Install Apache password tool
apt install apache2-utils

# Create password file
htpasswd -c /etc/apache2/.htpasswd admin

# Edit Apache config
nano /etc/apache2/sites-available/000-default.conf
```

Add inside `<VirtualHost>`:
```apache
<Directory "/var/www/html">
    AuthType Basic
    AuthName "VM Cloning Interface"
    AuthUserFile /etc/apache2/.htpasswd
    Require valid-user
</Directory>
```

Restart Apache:
```bash
systemctl restart apache2
```

### Enable HTTPS (Production)
```bash
# Install certbot
apt install certbot python3-certbot-apache

# Get SSL certificate
certbot --apache -d your-domain.com
```

---

## 🧪 Test the Installation

### 1. Test Web Access
```bash
curl http://localhost/
# Should return HTML content
```

### 2. Test PHP Execution
```bash
sudo -u www-data sudo /usr/sbin/qm list
# Should list VMs without errors
```

### 3. Test Clone Operation
1. Open `http://<proxmox-ip>/` in browser
2. Select "VM 102 - Rocky Linux"
3. Enter new VM ID: 301
4. Enter name: "test-clone"
5. Check "Full Clone"
6. Click "Clone VM"
7. Wait for completion
8. Verify: `qm list | grep 301`

### 4. Clean Up Test
```bash
qm stop 301
qm destroy 301
```

---

## 📊 Usage Examples

### Example 1: Clone Kali Linux
- Template: VM 101 - Kali Linux
- New ID: 201
- Name: "pentest-lab-01"
- Type: Full Clone
- Auto-start: Yes

### Example 2: Clone Windows 11
- Template: VM 100 - Windows 11
- New ID: 202
- Name: "workstation-jane"
- Type: Full Clone
- Storage: local-lvm
- Auto-start: No

### Example 3: Clone VyOS Router
- Template: VM 200 - VyOS
- New ID: 301
- Name: "dmz-router"
- Type: Full Clone
- Auto-start: Yes

---

## 🛠️ Common Issues & Quick Fixes

### Issue: "Permission Denied"
```bash
# Fix sudoers
echo "www-data ALL=(root) NOPASSWD: /usr/sbin/qm" > /etc/sudoers.d/proxmox-clone
chmod 440 /etc/sudoers.d/proxmox-clone
```

### Issue: "VM ID Already Exists"
```bash
# Check existing VMs
qm list

# Use a different ID that's not in use
```

### Issue: Apache Not Starting
```bash
# Check what's wrong
systemctl status apache2
journalctl -u apache2 -n 50

# Common fix: Check port 80
netstat -tlnp | grep :80

# Restart Apache
systemctl restart apache2
```

### Issue: Web Page Shows PHP Code
```bash
# Enable PHP module
a2enmod php8.2
systemctl restart apache2
```

### Issue: "Storage Full"
```bash
# Check storage
pvesm status

# Free up space or specify different storage in web interface
```

---

## 📁 File Locations

- Web files: `/var/www/html/`
- Apache config: `/etc/apache2/sites-available/000-default.conf`
- Apache logs: `/var/log/apache2/`
- Sudoers config: `/etc/sudoers.d/proxmox-clone`
- PHP config: `/etc/php/8.x/apache2/php.ini`

---

## 🔍 Useful Commands

```bash
# List all VMs
qm list

# Check VM status
qm status <vmid>

# View VM config
qm config <vmid>

# Monitor Apache logs
tail -f /var/log/apache2/access.log

# Monitor Proxmox logs
journalctl -u pveproxy -f

# Check disk usage
pvesm status

# Test PHP
php -v
php -m  # List modules

# Restart Apache
systemctl restart apache2

# Check Apache status
systemctl status apache2
```

---

## 📚 Next Steps

1. ✅ Test clone operations with each template
2. ✅ Configure HTTPS for secure access
3. ✅ Set up authentication
4. ✅ Configure automated backups of templates
5. ✅ Document your VM naming conventions
6. ✅ Create additional custom templates as needed
7. ✅ Train team members on the interface

---

## 💡 Tips & Best Practices

- **VM ID Ranges**: Keep templates (100-200), clones (201-999)
- **Naming**: Use descriptive names like "web-prod-01"
- **Full vs Linked**: Use Full Clone for production
- **Storage**: Monitor disk space before cloning
- **Updates**: Keep templates updated monthly
- **Backups**: Back up templates before major changes
- **Testing**: Test in non-production environment first
- **Monitoring**: Review Apache logs weekly
- **Security**: Always use HTTPS in production
- **Documentation**: Document custom configurations

---

## 🆘 Getting Help

1. **Check Logs**:
   ```bash
   tail -f /var/log/apache2/error.log
   journalctl -u apache2 -xe
   ```

2. **Verify Permissions**:
   ```bash
   sudo -u www-data sudo /usr/sbin/qm list
   ```

3. **Test Manually**:
   ```bash
   qm clone 100 999 --name test --full
   qm destroy 999
   ```

4. **Review Configuration**:
   ```bash
   cat /etc/sudoers.d/proxmox-clone
   apache2ctl -t  # Test Apache config
   ```

---

## 📞 Support Resources

- Proxmox Documentation: https://pve.proxmox.com/wiki/
- Apache Documentation: https://httpd.apache.org/docs/
- PHP Documentation: https://www.php.net/docs.php
- README.md: Detailed documentation
- GitHub Issues: (your repository)

---

**Installation Time**: ~5 minutes  
**Skill Level**: Intermediate  
**Maintenance**: Low  
**Recommended For**: Lab environments, development, rapid VM deployment

---

*Remember*: This is designed for internal lab use. For production, add authentication, HTTPS, and monitoring.
