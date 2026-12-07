<?php
/**
 * api.php: JSON backend for the Web Server settings page.
 *
 * Runs under the My Cloud web server (Apache + php-fpm, as root). Apache only
 * serves /apps/* to a browser logged in to the My Cloud dashboard, so this
 * script relies on that gate. On top of that: mutating actions must be POST
 * requests carrying the X-Requested-With header whose Origin or Referer
 * matches the dashboard host (X-Requested-With is also sent by cross-origin
 * XHR, so same-origin is the real CSRF boundary), and every value handed to
 * the shell is validated and escaped.
 */

header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: no-store');

$APP_DIR = dirname(dirname(realpath(__FILE__)));
$CTL     = $APP_DIR . '/bin/webserver-ctl.sh';
$CONF    = $APP_DIR . '/var/webserver.conf';
if (preg_match('/^Version:\s*(\S+)/m', @file_get_contents($APP_DIR . '/apkg.rc'), $m)) $VERSION = $m[1]; else $VERSION = '?';

function out($data, $code = 200) {
    http_response_code($code);
    echo json_encode($data, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
    exit;
}
function fail($msg, $code = 400) { out(['ok' => false, 'error' => $msg], $code); }

// True when the request's Origin or Referer authority equals HTTP_HOST.
function same_origin() {
    $host = strtolower($_SERVER['HTTP_HOST'] ?? '');
    if ($host === '') return false;
    foreach ([ $_SERVER['HTTP_ORIGIN'] ?? '', $_SERVER['HTTP_REFERER'] ?? '' ] as $u) {
        if ($u === '') continue;
        $p = parse_url($u);
        $auth = strtolower(($p['host'] ?? '') . (isset($p['port']) ? ':' . $p['port'] : ''));
        if ($auth !== '') return $auth === $host;
    }
    return false; // neither Origin nor Referer: reject mutating requests
}

// Run the ctl script and capture [exitcode, output].
function ctl($args, $timeout = 60) {
    global $CTL;
    $cmd = '/bin/sh ' . escapeshellarg($CTL);
    foreach ($args as $a) $cmd .= ' ' . escapeshellarg($a);
    $cmd .= ' 2>&1';
    $desc = [0 => ['file', '/dev/null', 'r'], 1 => ['pipe', 'w']];
    $proc = proc_open($cmd, $desc, $pipes, null,
        ['PATH' => '/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin']);
    if (!is_resource($proc)) return [127, 'could not start ctl script'];
    stream_set_blocking($pipes[1], false);
    $out = ''; $deadline = microtime(true) + $timeout;
    while (true) {
        $out .= (string)stream_get_contents($pipes[1]);
        $st = proc_get_status($proc);
        if (!$st['running']) { $out .= (string)stream_get_contents($pipes[1]); $rc = $st['exitcode']; break; }
        if (microtime(true) > $deadline) { proc_terminate($proc, 9); $rc = 124; $out .= "\n(timed out)"; break; }
        usleep(100000);
    }
    fclose($pipes[1]); proc_close($proc);
    return [$rc, trim($out)];
}

// Validate a proposed site root: absolute path, no metacharacters, exists.
function check_site_root($p) {
    if (!is_string($p) || $p === '') return 'site folder is not set';
    if ($p[0] !== '/') return 'path must be absolute (start with /)';
    if (strlen($p) > 512) return 'path too long';
    if (preg_match('/[^\w\/.,:\x20\-]/', $p)) return 'path contains unsupported characters';
    if (preg_match('/\/{2,}|\/\.{0,2}$/', $p) && $p !== '/') return 'path must be a plain directory path (no . or ..)';
    if (strpos($p, '..') !== false) return 'path must not contain ..';
    if (!is_dir($p)) return "directory $p does not exist on the NAS";
    return null;
}

function check_port($p) {
    if (!preg_match('/^\d+$/', (string)$p)) return 'port must be a number';
    $n = (int)$p;
    if ($n < 1024 || $n > 65535) return 'port must be between 1024 and 65535';
    return null;
}

function read_conf() {
    global $CONF;
    $site = ''; $port = 8080;
    foreach (@file($CONF, FILE_IGNORE_NEW_LINES) ?: [] as $line) {
        if ($line === '' || $line[0] === '#') continue;
        if (preg_match('/^SITE_ROOT=(.+)$/', $line, $m))  $site = trim(stripslashes($m[1]), '"\'');
        if (preg_match('/^LISTEN_PORT=(\d+)$/', $line, $m)) $port = (int)$m[1];
    }
    return ['site' => $site, 'port' => $port];
}

function write_conf($site, $port) {
    global $CONF;
    $dir = dirname($CONF);
    if (!is_dir($dir) && !@mkdir($dir, 0755, true)) return 'cannot create config dir';
    $txt = "# webserver.conf — managed by the dashboard settings page\n"
         . 'SITE_ROOT="' . addcslashes($site, '"\\') . '"' . "\n"
         . "LISTEN_PORT=$port\n";
    if (@file_put_contents($CONF, $txt) === false) return 'cannot write config file';
    @chmod($CONF, 0644);
    return null;
}

$action = $_GET['action'] ?? $_POST['action'] ?? '';
$is_mutating = $_SERVER['REQUEST_METHOD'] === 'POST'
    && ($_SERVER['HTTP_X_REQUESTED_WITH'] ?? '') === 'XMLHttpRequest';
if (in_array($action, ['save', 'start', 'stop', 'restart'], true)
    && (!$is_mutating || !same_origin())) {
    fail('mutating actions require a same-origin POST request', 403);
}

switch ($action) {
    case 'status': {
        [$rc, $out] = ctl(['status']);
        [$site, $port] = array_values(read_conf());
        $running = (strpos($out, 'running') === 0);
        $host = $_SERVER['HTTP_HOST'] ?? $_SERVER['SERVER_ADDR'] ?? 'nas';
        out([
            'ok'         => true,
            'running'    => $running,
            'configured' => ($site !== ''),
            'detail'     => $out,
            'site'       => $site,
            'port'     => $port,
            'url'      => 'http://' . preg_replace('/:\d+$/', '', $host) . ':' . $port . '/',
            'version'  => $VERSION,
        ]);
    }
    case 'save': {
        $site = trim((string)($_POST['site'] ?? ''));
        $port = trim((string)($_POST['port'] ?? ''));
        $e1 = check_site_root($site); if ($e1) fail($e1);
        $e2 = check_port($port);      if ($e2) fail($e2);
        if ($err = write_conf($site, (int)$port)) fail($err, 500);
        // Apply immediately (restart picks up the new Caddyfile)
        [$rc, $out] = ctl(['restart'], 90);
        out(['ok' => true, 'detail' => $out, 'running' => strpos($out, 'started') !== false]);
    }
    case 'start':    { [$rc, $out] = ctl(['start'], 90);    out(['ok' => $rc === 0, 'detail' => $out]); }
    case 'stop':     { [$rc, $out] = ctl(['stop'], 60);     out(['ok' => $rc === 0, 'detail' => $out]); }
    case 'restart':  { [$rc, $out] = ctl(['restart'], 90);  out(['ok' => $rc === 0, 'detail' => $out]); }
    default: fail('unknown action');
}
