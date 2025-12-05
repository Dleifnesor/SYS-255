/**
 * Proxmox VM Cloning Interface - JavaScript
 * Handles dynamic updates and user interactions
 */

document.addEventListener('DOMContentLoaded', function() {
    // Load VM list on page load
    loadVMList();
    
    // Setup refresh button
    const refreshBtn = document.getElementById('refreshBtn');
    if (refreshBtn) {
        refreshBtn.addEventListener('click', function(e) {
            e.preventDefault();
            loadVMList();
        });
    }
    
    // Form validation
    const cloneForm = document.getElementById('cloneForm');
    if (cloneForm) {
        cloneForm.addEventListener('submit', function(e) {
            const newid = document.getElementById('newid').value;
            const template = document.getElementById('template').value;
            
            if (!template) {
                alert('Please select a template VM');
                e.preventDefault();
                return false;
            }
            
            if (!newid || newid < 201 || newid > 999) {
                alert('Please enter a valid VM ID (201-999 recommended)');
                e.preventDefault();
                return false;
            }
            
            // Confirm clone operation
            const vmName = document.getElementById('name').value || 'VM-' + newid;
            const confirmMsg = `Clone VM ${template} to new VM ${newid} (${vmName})?\n\nThis operation may take a few minutes.`;
            
            if (!confirm(confirmMsg)) {
                e.preventDefault();
                return false;
            }
            
            // Show loading state
            const submitBtn = cloneForm.querySelector('button[type="submit"]');
            submitBtn.textContent = '⏳ Cloning...';
            submitBtn.disabled = true;
        });
    }
    
    // Template selection helper
    const templateSelect = document.getElementById('template');
    if (templateSelect) {
        templateSelect.addEventListener('change', function() {
            const selectedValue = this.value;
            const templateInfo = {
                '100': 'Windows 11 Desktop - Use for general workstations',
                '101': 'Kali Linux - Pre-configured for security testing',
                '102': 'Rocky Linux - Enterprise-ready server OS',
                '150': 'Windows Server 2025 - Domain services and server roles',
                '200': 'VyOS Router - Network appliance for routing/firewall'
            };
            
            const nameInput = document.getElementById('name');
            if (selectedValue && !nameInput.value) {
                const templateNames = {
                    '100': 'win11-clone',
                    '101': 'kali-clone',
                    '102': 'rocky-clone',
                    '150': 'winserver-clone',
                    '200': 'vyos-clone'
                };
                nameInput.placeholder = templateNames[selectedValue] || 'vm-clone';
            }
        });
    }
});

/**
 * Load and display the current VM list
 */
function loadVMList() {
    const vmListDiv = document.getElementById('vmList');
    
    if (!vmListDiv) return;
    
    // Show loading state
    vmListDiv.innerHTML = '<p class="loading">Loading VM list...</p>';
    
    // Fetch VM list via AJAX
    fetch('clone.php?action=list')
        .then(response => {
            if (!response.ok) {
                throw new Error('Network response was not ok');
            }
            return response.text();
        })
        .then(data => {
            vmListDiv.innerHTML = data;
            
            // Add timestamp
            const timestamp = new Date().toLocaleString();
            const timestampDiv = document.createElement('p');
            timestampDiv.style.fontSize = '0.85em';
            timestampDiv.style.color = '#6c757d';
            timestampDiv.style.marginTop = '10px';
            timestampDiv.style.fontStyle = 'italic';
            timestampDiv.textContent = `Last updated: ${timestamp}`;
            vmListDiv.appendChild(timestampDiv);
        })
        .catch(error => {
            console.error('Error loading VM list:', error);
            vmListDiv.innerHTML = `
                <p class="error">Failed to load VM list</p>
                <p style="font-size: 0.9em; color: #6c757d;">
                    Error: ${error.message}<br>
                    Please ensure the web server has proper permissions to execute Proxmox commands.
                </p>
            `;
        });
}

/**
 * Auto-refresh VM list every 30 seconds
 */
setInterval(function() {
    if (document.getElementById('vmList')) {
        loadVMList();
    }
}, 30000);

/**
 * Validate VM ID input in real-time
 */
const newidInput = document.getElementById('newid');
if (newidInput) {
    newidInput.addEventListener('input', function() {
        const value = parseInt(this.value);
        const helpText = this.nextElementSibling;
        
        if (value && value >= 1 && value <= 200) {
            helpText.textContent = '⚠️ Warning: This ID range is reserved for templates';
            helpText.style.color = '#f77f00';
        } else if (value && (value < 1 || value > 9999)) {
            helpText.textContent = '❌ Invalid VM ID (must be 1-9999)';
            helpText.style.color = '#e63946';
        } else if (value && value >= 201 && value <= 999) {
            helpText.textContent = '✅ Good choice - using recommended clone range';
            helpText.style.color = '#2a9d8f';
        } else {
            helpText.textContent = 'Enter a unique VM ID (recommended: 201-999)';
            helpText.style.color = '#6c757d';
        }
    });
}

/**
 * Show/hide storage field based on full clone selection
 */
const fullCloneCheckbox = document.getElementById('fullClone');
const storageGroup = document.querySelector('#storage').closest('.form-group');

if (fullCloneCheckbox && storageGroup) {
    fullCloneCheckbox.addEventListener('change', function() {
        if (!this.checked) {
            storageGroup.style.opacity = '0.5';
            storageGroup.querySelector('small').textContent = 
                'Storage option not needed for linked clones';
        } else {
            storageGroup.style.opacity = '1';
            storageGroup.querySelector('small').textContent = 
                'Leave empty to use default storage';
        }
    });
}
