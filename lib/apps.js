// Executed only by the explicit interactive relief action.
// No browser, account, network, accessibility, or system-wide automation access.
ObjC.import('AppKit');

function run(argv) {
    var ids = [
        'com.apple.Safari', 'com.google.Chrome', 'com.microsoft.edgemac',
        'org.mozilla.firefox', 'com.tencent.xinWeChat', 'com.tencent.qq',
        'com.tinyspeck.slackmacgap', 'com.hnc.Discord', 'com.spotify.client'
    ];
    function regular(id) {
        var list = $.NSRunningApplication.runningApplicationsWithBundleIdentifier(id);
        if (!list || Number(list.count) !== 1) return null;
        var app = list.objectAtIndex(0);
        if (app.terminated || Number(app.activationPolicy) !== 0) return null;
        return app;
    }
    if (argv.length === 1 && argv[0] === 'list') {
        return ids.filter(function(id){return regular(id)!==null;}).join('\n');
    }
    if (argv.length !== 2 || ids.indexOf(argv[1]) === -1) return 'not-allowed';
    var obj = regular(argv[1]);
    if (argv[0] === 'status') return obj ? 'running' : 'absent';
    if (argv[0] !== 'quit' || !obj) return 'skipped';
    if (obj.active) return 'frontmost';
    return obj.terminate ? 'requested' : 'declined';
}
