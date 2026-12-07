<?php /* Settings UI for the Web Server app; loaded into the dashboard app page. */ ?>
<style>
#ws-box { max-width: 820px; font-family: inherit; font-size: 13px; }
#ws-box h3 { margin: 8px 0 4px; }
#ws-box .ws-row { margin: 10px 0; }
#ws-box label { display: inline-block; width: 110px; font-weight: 600; }
#ws-box input[type=text] { width: 420px; padding: 5px 8px; border: 1px solid #bbb; border-radius: 4px; }
#ws-box input[type=number] { width: 110px; padding: 5px 8px; border: 1px solid #bbb; border-radius: 4px; }
#ws-box button { padding: 6px 18px; border: 1px solid #888; border-radius: 4px; background: #eee; cursor: pointer; margin-right: 8px; }
#ws-box button.primary { background: #1e6fb4; border-color: #1e6fb4; color: #fff; }
#ws-box .ws-status { padding: 10px 12px; border-radius: 4px; margin: 12px 0; }
#ws-status.run  { background: #e6f4e6; color: #1c6b1c; border: 1px solid #a9d3a9; }
#ws-status.down { background: #fdeeee; color: #8b1d1d; border: 1px solid #e0a9a9; }
#ws-msg { color: #333; min-height: 18px; margin: 8px 0; }
#ws-msg.err { color: #b00; }
#ws-url a { font-weight: 600; }
</style>
<div id="ws-box">
  <h3>Web Server (Caddy)</h3>
  <div id="ws-status" class="ws-status">Loading…</div>
  <div id="ws-url" class="ws-row"></div>
  <div class="ws-row">
    <label for="ws-site">Site folder</label>
    <input type="text" id="ws-site" autocomplete="off" spellcheck="false">
  </div>
  <div class="ws-row">
    <label for="ws-port">Port</label>
    <input type="number" id="ws-port" min="1024" max="65535">
  </div>
  <div class="ws-row">
    <button id="ws-save" class="primary">Save &amp; apply</button>
    <button id="ws-restart">Restart</button>
    <button id="ws-stop">Stop</button>
    <button id="ws-start">Start</button>
  </div>
  <div id="ws-msg"></div>
</div>
<script>
(function () {
  if (!window.jQuery) return;
  var $ = window.jQuery;
  function msg(t, err) { $('#ws-msg').text(t).toggleClass('err', !!err); }
  function refresh() {
    $.getJSON('/apps/webserver/api.php?action=status', function (d) {
      if (!d.ok) { msg(d.error || 'unknown error', true); return; }
      $('#ws-status')
        .toggleClass('run', d.running).toggleClass('down', !d.running)
        .text(d.running ? 'Running (' + d.detail + ')'
                        : (d.configured ? 'Stopped' : 'Not configured — set a site folder below'));
      $('#ws-url').empty();
      if (d.running && d.url) {
        $('#ws-url').append('Your site: ',
          $('<a>', { href: d.url, target: '_blank', text: d.url }));
      }
      $('#ws-site').val(d.site); $('#ws-port').val(d.port);
    }).fail(function () { msg('cannot reach the app API', true); });
  }
  function act(action, data, done) {
    $.post('/apps/webserver/api.php?action=' + action, $.extend(data || {}, {}),
      null, 'json')
      .done(function (d) {
        if (d.ok) { msg(d.detail || 'OK'); refresh(); done && done(d); }
        else msg(d.error || 'failed', true);
      })
      .fail(function (x) {
        var e = (x.responseJSON && x.responseJSON.error) || 'request failed';
        msg(e, true);
      });
  }
  // jQuery always sends X-Requested-With on $.post → the API accepts these as mutating POSTs.
  $('#ws-save').on('click', function () {
    act('save', { site: $('#ws-site').val(), port: $('#ws-port').val() });
  });
  $('#ws-restart').on('click', function () { act('restart'); });
  $('#ws-stop').on('click',   function () { act('stop'); });
  $('#ws-start').on('click',  function () { act('start'); });
  refresh();
})();
</script>
