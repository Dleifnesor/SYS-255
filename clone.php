<?php
/**
 * Proxmox VM Cloning Backend
 * Handles VM clone operations via Proxmox qm commands
 */

// Security settings
error_reporting(0);
ini_set('display_errors', 0);

// Content type
header('Content-Type: text/html; charset=utf-8');

// Security: Whitelist allowed VM template IDs
$allowed_templates = [100, 101, 102, 150, 200];

// Security: Validate and sanitize inputs
function sanitize_input($input, $type = 'string') {
    $input = trim($input);
    
    switch ($type) {
        case 'int':
            return filter_var($input, FILTER_VALIDATE_INT);
        case 'vmid':
            // VM ID should be numeric and within reasonable range
            $vmid = filter_var($input, FILTER_VALIDATE_INT);
            if ($vmid >= 100 && $vmid <= 9999) {
                return $vmid;
            }
            return false;
        case 'name':
            // VM name: alphanumeric, hyphens, underscores only
            return preg_replace('/[^a-zA-Z0-9_-]/', '', $input);
        case 'storage':
            // Storage name: alphanumeric, hyphens, underscores only
            return preg_replace('/[^a-zA-Z0-9_-]/', '', $input);
        default:
            return htmlspecialchars($input, ENT_QUOTES, 'UTF-8');
    }
}

// Function to execute qm command safely
function execute_qm_command($command) {
    // Use sudo to execute as root (requires proper sudoers configuration)
    $full_command = "sudo /usr/sbin/qm " . escapeshellcmd($command) . " 2>&1";
    
    $output = [];
    $return_var = 0;
    
    exec($full_command, $output, $return_var);
    
    return [
        'output' => implode("\n", $output),
        'success' => ($return_var === 0)
    ];
}

// Handle AJAX request for VM list
if (isset($_GET['action']) && $_GET['action'] === 'list') {
    $result = execute_qm_command("list");
    
    if ($result['success']) {
        echo "<pre>" . htmlspecialchars($result['output']) . "</pre>";
    } else {
        echo "<p class='error'>Failed to retrieve VM list</p>";
        echo "<pre>" . htmlspecialchars($result['output']) . "</pre>";
    }
    exit;
}

// Handle clone request
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    ?>
    <!DOCTYPE html>
    <html lang="en">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Clone Operation Result</title>
        <link rel="stylesheet" href="style.css">
    </head>
    <body>
        <div class="container">
            <div class="card">
                <h2>🔄 Clone Operation</h2>
                <?php
                
                // Get and validate inputs
                $template = sanitize_input($_POST['template'] ?? '', 'vmid');
                $newid = sanitize_input($_POST['newid'] ?? '', 'vmid');
                $name = sanitize_input($_POST['name'] ?? '', 'name');
                $storage = sanitize_input($_POST['storage'] ?? '', 'storage');
                $fullClone = isset($_POST['fullClone']) ? true : false;
                $startAfter = isset($_POST['startAfterClone']) ? true : false;
                
                // Validate template
                if (!$template || !in_array($template, $allowed_templates)) {
                    echo "<p class='error'>❌ Error: Invalid template ID</p>";
                    echo "<p><a href='index.html' class='btn-secondary'>← Back</a></p>";
                    exit;
                }
                
                // Validate new VM ID
                if (!$newid || $newid < 201 || $newid > 9999) {
                    echo "<p class='error'>❌ Error: Invalid new VM ID (must be 201-9999)</p>";
                    echo "<p><a href='index.html' class='btn-secondary'>← Back</a></p>";
                    exit;
                }
                
                // Check if new VM ID already exists
                $check_result = execute_qm_command("list");
                if (strpos($check_result['output'], (string)$newid) !== false) {
                    echo "<p class='error'>❌ Error: VM ID {$newid} already exists!</p>";
                    echo "<p><a href='index.html' class='btn-secondary'>← Back</a></p>";
                    exit;
                }
                
                // Build clone command
                $clone_cmd = "clone {$template} {$newid}";
                
                if ($name) {
                    $clone_cmd .= " --name " . escapeshellarg($name);
                }
                
                if ($storage) {
                    $clone_cmd .= " --storage " . escapeshellarg($storage);
                }
                
                if ($fullClone) {
                    $clone_cmd .= " --full";
                }
                
                // Execute clone
                echo "<div class='info-box'>";
                echo "<p><strong>Template:</strong> VM {$template}</p>";
                echo "<p><strong>New VM ID:</strong> {$newid}</p>";
                if ($name) echo "<p><strong>Name:</strong> {$name}</p>";
                echo "<p><strong>Clone Type:</strong> " . ($fullClone ? "Full Clone" : "Linked Clone") . "</p>";
                echo "</div>";
                
                echo "<h3>Executing clone operation...</h3>";
                echo "<div class='output'>";
                echo "<pre>";
                
                $result = execute_qm_command($clone_cmd);
                
                if ($result['success']) {
                    echo htmlspecialchars($result['output']);
                    echo "\n\n✅ Clone operation completed successfully!";
                    
                    // Start VM if requested
                    if ($startAfter) {
                        echo "\n\n🚀 Starting VM {$newid}...";
                        $start_result = execute_qm_command("start {$newid}");
                        echo "\n" . htmlspecialchars($start_result['output']);
                        
                        if ($start_result['success']) {
                            echo "\n\n✅ VM started successfully!";
                        } else {
                            echo "\n\n⚠️  VM cloned but failed to start automatically. You can start it manually.";
                        }
                    }
                    
                    echo "</pre>";
                    echo "</div>";
                    
                    echo "<div class='success-box'>";
                    echo "<h3>✅ Success!</h3>";
                    echo "<p>VM {$newid} has been created successfully.</p>";
                    echo "<p>You can now access and configure the new VM through the Proxmox web interface.</p>";
                    echo "</div>";
                    
                } else {
                    echo htmlspecialchars($result['output']);
                    echo "\n\n❌ Clone operation failed!";
                    echo "</pre>";
                    echo "</div>";
                    
                    echo "<div class='error-box'>";
                    echo "<h3>❌ Error</h3>";
                    echo "<p>The clone operation encountered an error. Please check the output above for details.</p>";
                    echo "</div>";
                }
                
                echo "<p><a href='index.html' class='btn-primary'>← Back to Clone Interface</a></p>";
                
                ?>
            </div>
        </div>
    </body>
    </html>
    <?php
    exit;
}

// If accessed directly without POST
header('Location: index.html');
exit;
?>
