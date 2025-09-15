#!/usr/bin/env perl
use Mojolicious::Lite -signatures;
use File::Find;
use File::Spec;
use File::Copy;
use File::Path qw(make_path remove_tree);
use JSON;
use Encode qw(decode_utf8 encode_utf8);
use Cwd qw(abs_path);

# Configuration
my $UPLOAD_DIR = './uploads';
my $SCRIPTS_DIR = './scripts';

# Create directories if they don't exist
make_path($UPLOAD_DIR) unless -d $UPLOAD_DIR;
make_path($SCRIPTS_DIR) unless -d $SCRIPTS_DIR;

# Middleware for CORS
app->hook(before_dispatch => sub {
    my $c = shift;
    $c->res->headers->header('Access-Control-Allow-Origin' => '*');
    $c->res->headers->header('Access-Control-Allow-Methods' => 'GET, POST, PUT, DELETE, OPTIONS');
    $c->res->headers->header('Access-Control-Allow-Headers' => 'Content-Type');
});

# Handle preflight requests
options '/*' => sub {
    my $c = shift;
    $c->render(text => '', status => 200);
};

# Static files
app->static->paths(['./public']);

# Main page
get '/' => sub {
    my $c = shift;
    $c->render(template => 'index');
};

# API Routes
group {
    under '/api';
    
    # Get file list
    get '/files' => sub {
        my $c = shift;
        my $dir = $c->param('dir') || '.';
        
        my @files = ();
        
        if (-d $dir && abs_path($dir)) {
            opendir(my $dh, $dir) or return $c->render(json => {error => "Cannot read directory: $!"});
            
            while (my $file = readdir($dh)) {
                next if $file =~ /^\.\.?$/;
                
                my $path = File::Spec->catfile($dir, $file);
                my @stat = stat($path);
                
                push @files, {
                    name => $file,
                    path => $path,
                    size => $stat[7] // 0,
                    modified => $stat[9] // 0,
                    is_directory => -d $path ? 1 : 0,
                    permissions => (@stat ? sprintf("%04o", $stat[2] & 07777) : '')
                };
            }
            closedir($dh);
        }
        
        $c->render(json => {
            current_dir => abs_path($dir),
            files => \@files
        });
    };
    
    # Get file content
    get '/files/content' => sub {
        my $c = shift;
        my $file = $c->param('file');
        
        unless ($file && -f $file) {
            return $c->render(json => {error => 'File not found'}, status => 404);
        }
        
        open(my $fh, '<:encoding(UTF-8)', $file) or 
            return $c->render(json => {error => "Cannot read file: $!"}, status => 500);
        
        my $content = do { local $/; <$fh> };
        close($fh);
        
        $c->render(json => {
            file => $file,
            content => $content
        });
    };
    
    # Save file content
    post '/files/save' => sub {
        my $c = shift;
        my $file = $c->param('file');
        my $content = $c->param('content');
        
        unless ($file) {
            return $c->render(json => {error => 'File path required'}, status => 400);
        }
        
        open(my $fh, '>:encoding(UTF-8)', $file) or
            return $c->render(json => {error => "Cannot write file: $!"}, status => 500);
        
        print $fh $content;
        close($fh);
        
        $c->render(json => {success => 1, message => 'File saved successfully'});
    };
    
    # Delete file
    del '/files' => sub {
        my $c = shift;
        my $file = $c->param('file');
        
        unless ($file && (-f $file || -d $file)) {
            return $c->render(json => {error => 'File not found'}, status => 404);
        }
        
        my $success;
        if (-d $file) {
            $success = remove_tree($file);
        } else {
            $success = unlink($file);
        }
        
        if ($success) {
            $c->render(json => {success => 1, message => 'File deleted successfully'});
        } else {
            $c->render(json => {error => "Cannot delete file: $!"}, status => 500);
        }
    };
    
    # Upload file
    post '/upload' => sub {
        my $c = shift;
        my $upload = $c->req->upload('file');
        
        unless ($upload) {
            return $c->render(json => {error => 'No file uploaded'}, status => 400);
        }
        
        my $filename = $upload->filename;
        my $target_dir = $c->param('target_dir') || $UPLOAD_DIR;
        
        make_path($target_dir) unless -d $target_dir;
        
        my $target_path = File::Spec->catfile($target_dir, $filename);
        $upload->move_to($target_path);
        
        $c->render(json => {
            success => 1,
            message => 'File uploaded successfully',
            file => $target_path
        });
    };
    
    # Execute script
    post '/execute' => sub {
        my $c = shift;
        my $script = $c->param('script');
        my $args = $c->param('args') || '';
        
        unless ($script) {
            return $c->render(json => {error => 'Script required'}, status => 400);
        }
        
        # Convert relative paths to absolute for consistent checking
        my $abs_script = File::Spec->rel2abs($script);
        my $abs_scripts_dir = File::Spec->rel2abs($SCRIPTS_DIR);
        
        # Security check - only allow scripts from scripts directory
        unless ($abs_script =~ /^\Q$abs_scripts_dir\E/) {
            return $c->render(json => {
                error => 'Script must be in scripts directory',
                debug => {
                    script => $script,
                    abs_script => $abs_script,
                    scripts_dir => $abs_scripts_dir,
                    check_path => $SCRIPTS_DIR
                }
            }, status => 403);
        }
        
        unless (-f $script) {
            return $c->render(json => {error => 'Script not found'}, status => 404);
        }
        
        # For Windows, we need to explicitly call perl for .pl files
        my $cmd;
        if ($^O eq 'MSWin32' && $script =~ /\.pl$/i) {
            $cmd = "perl \"$script\" $args";
        } else {
            $cmd = "\"$script\" $args";
        }
        
        my $output = `$cmd 2>&1`;
        my $exit_code = $? >> 8;
        
        # Add debug information if there's an error
        my $response = {
            command => $cmd,
            output => $output,
            exit_code => $exit_code,
            success => $exit_code == 0 ? 1 : 0
        };
        
        # Add debug info for troubleshooting
        if ($exit_code != 0) {
            $response->{debug} = {
                script_exists => -f $script ? 1 : 0,
                script_readable => -r $script ? 1 : 0,
                working_directory => Cwd::getcwd(),
                perl_version => $],
                os => $^O,
                error_code => $?,
                raw_exit_code => $?
            };
        }
        
        $c->render(json => $response);
    };
    
    # Get system info
    get '/system' => sub {
        my $c = shift;
        
        my $info = {
            os => $^O,
            perl_version => $],
            current_dir => Cwd::getcwd(),
            uptime => `uptime 2>/dev/null` || 'N/A',
            disk_usage => `df -h . 2>/dev/null` || 'N/A'
        };
        
        $c->render(json => $info);
    };
};

# Configure port from environment variable or command line
my $port = $ENV{PORT} || 3000;

# Allow port configuration via command line
if (@ARGV && $ARGV[0] =~ /^\d+$/) {
    $port = shift @ARGV;
}

# Start the application
if (@ARGV && $ARGV[0] eq 'daemon') {
    push @ARGV, '-l', "http://*:$port";
}

app->start;

__DATA__

@@ index.html.ep
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Perl Shell - Server Management</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.1.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.0.0/css/all.min.css" rel="stylesheet">
    <style>
        .terminal {
            background-color: #1e1e1e;
            color: #ffffff;
            font-family: 'Courier New', monospace;
            min-height: 300px;
            border-radius: 8px;
            padding: 15px;
            overflow-y: auto;
        }
        .file-item {
            cursor: pointer;
            padding: 8px;
            border-radius: 4px;
            margin: 2px 0;
        }
        .file-item:hover {
            background-color: #f8f9fa;
        }
        .directory {
            color: #007bff;
            font-weight: bold;
        }
        .file {
            color: #6c757d;
        }
        .navbar-brand {
            font-weight: bold;
        }
        .card-header {
            background: linear-gradient(45deg, #007bff, #0056b3);
            color: white;
        }
        .status-success {
            color: #28a745;
        }
        .status-error {
            color: #dc3545;
        }
    </style>
</head>
<body>
    <nav class="navbar navbar-expand-lg navbar-dark bg-dark">
        <div class="container-fluid">
            <a class="navbar-brand" href="#"><i class="fas fa-terminal"></i> Perl Shell</a>
            <div class="navbar-nav ms-auto">
                <span class="navbar-text" data-bind="text: 'Directory: ' + currentDirectory()"></span>
            </div>
        </div>
    </nav>

    <div class="container-fluid mt-4">
        <div class="row">
            <!-- File Manager -->
            <div class="col-md-6">
                <div class="card">
                    <div class="card-header">
                        <h5><i class="fas fa-folder-open"></i> File Manager</h5>
                    </div>
                    <div class="card-body">
                        <div class="mb-3">
                            <div class="input-group">
                                <input type="text" class="form-control" data-bind="value: currentDirectory" placeholder="Directory path">
                                <button class="btn btn-outline-secondary" data-bind="click: loadFiles">
                                    <i class="fas fa-sync-alt"></i> Refresh
                                </button>
                            </div>
                        </div>
                        
                        <div class="mb-3">
                            <input type="file" class="form-control" id="fileUpload" multiple>
                            <button class="btn btn-primary mt-2" data-bind="click: uploadFiles">
                                <i class="fas fa-upload"></i> Upload Files
                            </button>
                        </div>
                        
                        <div style="max-height: 400px; overflow-y: auto;">
                            <!-- ko foreach: files -->
                            <div class="file-item d-flex justify-content-between align-items-center" 
                                 data-bind="css: {directory: is_directory, file: !is_directory}, click: $parent.selectFile">
                                <div>
                                    <i data-bind="css: is_directory ? 'fas fa-folder' : 'fas fa-file'"></i>
                                    <span data-bind="text: name"></span>
                                </div>
                                <div class="btn-group btn-group-sm">
                                    <!-- ko if: !is_directory -->
                                    <button class="btn btn-outline-primary" data-bind="click: $parent.editFile">
                                        <i class="fas fa-edit"></i>
                                    </button>
                                    <!-- /ko -->
                                    <button class="btn btn-outline-danger" data-bind="click: $parent.deleteFile">
                                        <i class="fas fa-trash"></i>
                                    </button>
                                </div>
                            </div>
                            <!-- /ko -->
                        </div>
                    </div>
                </div>
            </div>
            
            <!-- Script Execution -->
            <div class="col-md-6">
                <div class="card">
                    <div class="card-header">
                        <h5><i class="fas fa-play-circle"></i> Script Execution</h5>
                    </div>
                    <div class="card-body">
                        <div class="mb-3">
                            <label class="form-label">Script Path:</label>
                            <input type="text" class="form-control" data-bind="value: scriptPath" 
                                   placeholder="./scripts/example.pl">
                        </div>
                        <div class="mb-3">
                            <label class="form-label">Arguments:</label>
                            <input type="text" class="form-control" data-bind="value: scriptArgs" 
                                   placeholder="arg1 arg2 arg3">
                        </div>
                        <button class="btn btn-success" data-bind="click: executeScript">
                            <i class="fas fa-play"></i> Execute Script
                        </button>
                        
                        <div class="mt-3">
                            <h6>Output:</h6>
                            <div class="terminal" data-bind="html: scriptOutput"></div>
                        </div>
                    </div>
                </div>
            </div>
        </div>
        
        <!-- File Editor Modal -->
        <div class="modal fade" id="fileEditorModal" tabindex="-1">
            <div class="modal-dialog modal-lg">
                <div class="modal-content">
                    <div class="modal-header">
                        <h5 class="modal-title">Edit File: <span data-bind="text: editingFile"></span></h5>
                        <button type="button" class="btn-close" data-bs-dismiss="modal"></button>
                    </div>
                    <div class="modal-body">
                        <textarea class="form-control" rows="20" data-bind="value: fileContent" 
                                  style="font-family: 'Courier New', monospace;"></textarea>
                    </div>
                    <div class="modal-footer">
                        <button type="button" class="btn btn-secondary" data-bs-dismiss="modal">Cancel</button>
                        <button type="button" class="btn btn-primary" data-bind="click: saveFile">Save File</button>
                    </div>
                </div>
            </div>
        </div>
        
        <!-- System Info -->
        <div class="row mt-4">
            <div class="col-12">
                <div class="card">
                    <div class="card-header">
                        <h5><i class="fas fa-info-circle"></i> System Information</h5>
                    </div>
                    <div class="card-body">
                        <div class="row" data-bind="with: systemInfo">
                            <div class="col-md-3">
                                <strong>OS:</strong> <span data-bind="text: os"></span>
                            </div>
                            <div class="col-md-3">
                                <strong>Perl:</strong> <span data-bind="text: perl_version"></span>
                            </div>
                            <div class="col-md-6">
                                <strong>Current Dir:</strong> <span data-bind="text: current_dir"></span>
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    </div>

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.1.3/dist/js/bootstrap.bundle.min.js"></script>
    <script src="https://cdnjs.cloudflare.com/ajax/libs/knockout/3.5.1/knockout-latest.min.js"></script>
    <script>
        function ShellViewModel() {
            var self = this;
            
            // Observables
            self.currentDirectory = ko.observable('.');
            self.files = ko.observableArray([]);
            self.scriptPath = ko.observable('./scripts/example.pl');
            self.scriptArgs = ko.observable('');
            self.scriptOutput = ko.observable('');
            self.editingFile = ko.observable('');
            self.fileContent = ko.observable('');
            self.systemInfo = ko.observable({});
            
            // Load files in directory
            self.loadFiles = function() {
                fetch('/api/files?dir=' + encodeURIComponent(self.currentDirectory()))
                    .then(response => response.json())
                    .then(data => {
                        if (data.error) {
                            alert('Error: ' + data.error);
                            return;
                        }
                        self.files(data.files);
                        self.currentDirectory(data.current_dir);
                    })
                    .catch(error => {
                        console.error('Error:', error);
                        alert('Failed to load files');
                    });
            };
            
            // Select file/directory
            self.selectFile = function(file) {
                if (file.is_directory) {
                    self.currentDirectory(file.path);
                    self.loadFiles();
                }
            };
            
            // Edit file
            self.editFile = function(file) {
                self.editingFile(file.path);
                
                fetch('/api/files/content?file=' + encodeURIComponent(file.path))
                    .then(response => response.json())
                    .then(data => {
                        if (data.error) {
                            alert('Error: ' + data.error);
                            return;
                        }
                        self.fileContent(data.content);
                        new bootstrap.Modal(document.getElementById('fileEditorModal')).show();
                    })
                    .catch(error => {
                        console.error('Error:', error);
                        alert('Failed to load file content');
                    });
            };
            
            // Save file
            self.saveFile = function() {
                var formData = new FormData();
                formData.append('file', self.editingFile());
                formData.append('content', self.fileContent());
                
                fetch('/api/files/save', {
                    method: 'POST',
                    body: formData
                })
                .then(response => response.json())
                .then(data => {
                    if (data.error) {
                        alert('Error: ' + data.error);
                        return;
                    }
                    alert('File saved successfully');
                    bootstrap.Modal.getInstance(document.getElementById('fileEditorModal')).hide();
                })
                .catch(error => {
                    console.error('Error:', error);
                    alert('Failed to save file');
                });
            };
            
            // Delete file
            self.deleteFile = function(file) {
                if (!confirm('Are you sure you want to delete ' + file.name + '?')) {
                    return;
                }
                
                fetch('/api/files?file=' + encodeURIComponent(file.path), {
                    method: 'DELETE'
                })
                .then(response => response.json())
                .then(data => {
                    if (data.error) {
                        alert('Error: ' + data.error);
                        return;
                    }
                    alert('File deleted successfully');
                    self.loadFiles();
                })
                .catch(error => {
                    console.error('Error:', error);
                    alert('Failed to delete file');
                });
            };
            
            // Upload files
            self.uploadFiles = function() {
                var fileInput = document.getElementById('fileUpload');
                var files = fileInput.files;
                
                if (files.length === 0) {
                    alert('Please select files to upload');
                    return;
                }
                
                for (var i = 0; i < files.length; i++) {
                    var formData = new FormData();
                    formData.append('file', files[i]);
                    formData.append('target_dir', self.currentDirectory());
                    
                    fetch('/api/upload', {
                        method: 'POST',
                        body: formData
                    })
                    .then(response => response.json())
                    .then(data => {
                        if (data.error) {
                            alert('Error: ' + data.error);
                            return;
                        }
                        console.log('File uploaded:', data.file);
                    })
                    .catch(error => {
                        console.error('Error:', error);
                        alert('Failed to upload file');
                    });
                }
                
                setTimeout(() => {
                    self.loadFiles();
                    fileInput.value = '';
                }, 1000);
            };
            
            // Execute script
            self.executeScript = function() {
                var formData = new FormData();
                formData.append('script', self.scriptPath());
                formData.append('args', self.scriptArgs());
                
                self.scriptOutput('<span class="status-info">Executing script...</span>');
                
                fetch('/api/execute', {
                    method: 'POST',
                    body: formData
                })
                .then(response => response.json())
                .then(data => {
                    var output = '<strong>Command:</strong> ' + data.command + '<br>';
                    output += '<strong>Exit Code:</strong> ' + data.exit_code + '<br>';
                    
                    if (data.error) {
                        output += '<strong>Error:</strong> <span style="color: #dc3545">' + data.error + '</span><br>';
                    }
                    
                    if (data.debug) {
                        output += '<strong>Debug Info:</strong><br>';
                        output += '<small>';
                        output += 'Script exists: ' + (data.debug.script_exists ? 'Yes' : 'No') + '<br>';
                        output += 'Script readable: ' + (data.debug.script_readable ? 'Yes' : 'No') + '<br>';
                        output += 'Working directory: ' + data.debug.working_directory + '<br>';
                        output += 'OS: ' + data.debug.os + '<br>';
                        output += 'Perl version: ' + data.debug.perl_version + '<br>';
                        output += '</small>';
                    }
                    
                    output += '<strong>Output:</strong><br>';
                    output += '<pre style="color: ' + (data.success ? '#28a745' : '#dc3545') + '">';
                    output += data.output.replace(/</g, '&lt;').replace(/>/g, '&gt;');
                    output += '</pre>';
                    
                    self.scriptOutput(output);
                })
                .catch(error => {
                    console.error('Error:', error);
                    self.scriptOutput('<span class="status-error">Failed to execute script</span>');
                });
            };
            
            // Load system info
            self.loadSystemInfo = function() {
                fetch('/api/system')
                    .then(response => response.json())
                    .then(data => {
                        self.systemInfo(data);
                    })
                    .catch(error => {
                        console.error('Error:', error);
                    });
            };
            
            // Initialize
            self.loadFiles();
            self.loadSystemInfo();
        }
        
        // Apply Knockout bindings
        ko.applyBindings(new ShellViewModel());
    </script>
</body>
</html>
