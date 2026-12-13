$(document).on('turbo:load', function (event) {
    hideLoader();

    // Action Cable: the console's own admin-only channel (TcpDebugChannel, room "tcp_debug", #3).
    // The probe result is shown from the XHR answer; the broadcast is only logged.
    App.cable.subscriptions.create("TcpDebugChannel", {
        connected() {
            console.log("TCP Debug Client connected to TcpDebugChannel");
        },
        rejected() {
            console.log("TCP Debug Client rejected by TcpDebugChannel (admins only)");
        },
        disconnected() {
            console.log("TCP Debug Client Disconnected");
        },
        received(data) {
            if (data["topic"] == "tcp_debug")
                console.log("TCP DEBUG", data);
        }
    });

    $("#ping-host").keypress(function (event) { if (event.keyCode == 13) { $('#ping').click(); } });
    $("#telnet-host").keypress(function (event) { if (event.keyCode == 13) { $('#telnet').click(); } });
    $("#telnet-port").keypress(function (event) { if (event.keyCode == 13) { $('#telnet').click(); } });
});

function hideLoader() {
    $(".loader").hide();
    $(".tcp-debug-response").show();
}

function showLoader() {
    $(".loader").show();
    $(".tcp-debug-response").hide();
}

// The action's JSON debug_status, green on success and red otherwise; any other answer (an expired
// session's 401, a denial, a 500) shows the page's translated "request failed" and the HTTP status
// (#9). Always as text: the message echoes what the admin typed (#8).
function showAnswer(jqXHR, ok) {
    const json = jqXHR.responseJSON;
    const message = json && json["debug_status"];
    if (message) {
        $("#response").text(message).toggleClass("text-success", ok).toggleClass("text-danger", !ok);
    } else {
        const status = jqXHR.status ? ` (HTTP ${jqXHR.status})` : "";
        $("#response").text($("#tcp-debug").data("requestFailed") + status).removeClass("text-success").addClass("text-danger");
    }
}

function startTest(element) {
    $("#response").empty();
    const typeOfTest = $(element).attr("id");
    showLoader();
    // The action's URL is written by the page (#7).
    $.get($("#tcp-debug").data("url"), {
        test: typeOfTest,
        host: $(`#${typeOfTest}-host`).val(),
        port: $(`#${typeOfTest}-port`).val()
    }).then(function (data, textStatus, jqXHR) {
        showAnswer(jqXHR, true);
    }, function (jqXHR) {
        showAnswer(jqXHR, false);
    }).always(hideLoader);
}
