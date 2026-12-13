
$(document).on('turbo:load', function (event) {
    hideLoader();

    console.log("Into TCP Debug");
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
            if(data["topic"] == "tcp_debug")
                console.log("TCP DEBUG", data);
        }
    });

    $("#ping-host").keypress(function(event){if(event.keyCode == 13){$('#ping').click();}});
    $("#telnet-host").keypress(function(event){if(event.keyCode == 13){$('#telnet').click();}});
    $("#telnet-port").keypress(function(event){if(event.keyCode == 13){$('#telnet').click();}});
});

function hideLoader() {
    $(".loader").hide();
    $(".tcp-debug-response").show();
}

function showLoader() {
    $(".loader").show();
    $(".tcp-debug-response").hide();
}

function startTest(element) {
    $("#response").empty();
    typeOfTest = $(element).attr("id");
    host = $(`#${typeOfTest}-host`).val();
    port = $(`#${typeOfTest}-port`).val();
    // console.log(typeOfTest)
    // console.log(host)
    // console.log(port)
    showLoader();
    $.get("#{rails_admin.send('tcp_debug_path')}", {
        test: typeOfTest,
        host: host,
        port: port
    }).then(function (params) {
        // console.log("OK", params)
        $("#response").html(params["debug_status"]).removeClass("text-danger").addClass("text-success");
    }).catch(function (params) {
        // console.log("KO", params)
        $("#response").html(params["responseJSON"]["debug_status"]).removeClass("text-success").addClass("text-danger");
    }).always(hideLoader);
}
