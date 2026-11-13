const max = 100;
let maxFuel = 100;
const fuelSound = new Audio('fuel.mp3');
fuelSound.volume = 0.5;

const RESOURCE_NAME = window.GetParentResourceName ? window.GetParentResourceName() : 'zyra_fuel';

let adminStationsList = [];
let selectedStationId = null;
let currentTab = 'gasolineras';
let selectedPaymentMethod = 'cash';
let selectedJerryPaymentMethod = 'cash';
let refuelInterval = null;

// Leaflet Map System matching zyra_dealerships
const center_x = 117.3;
const center_y = 172.8;
const scale_x = 0.02072;
const scale_y = 0.0205;

let leafletMap = null;
let mapMarkersGroup = [];

const CUSTOM_CRS = L.extend({}, L.CRS.Simple, {
    projection: L.Projection.LonLat,
    scale: function (zoom) {
        return Math.pow(2, zoom);
    },
    zoom: function (sc) {
        return Math.log(sc) / 0.6931471805599453;
    },
    distance: function (pos1, pos2) {
        var x_difference = pos2.lng - pos1.lng;
        var y_difference = pos2.lat - pos1.lat;
        return Math.sqrt(x_difference * x_difference + y_difference * y_difference);
    },
    transformation: new L.Transformation(scale_x, center_x, -scale_y, center_y),
    infinite: true
});

function initMap(stations = []) {
    if (leafletMap) {
        leafletMap.remove();
        leafletMap = null;
    }

    var mapTiles = L.tileLayer('./assets/mapStyles/{z}/{x}/{y}.jpg', {
        minZoom: 0,
        maxZoom: 5,
        noWrap: true,
        id: 'styleAtlas map'
    });

    leafletMap = L.map('map-container', {
        crs: CUSTOM_CRS,
        minZoom: 1.5,
        maxZoom: 5,
        boxZoom: false,
        maxNativeZoom: 5,
        preferCanvas: true,
        layers: [mapTiles],
        center: [0, 300],
        zoom: 1.5,
        zoomControl: false,
        maxBoundsViscosity: 1.0,
        tms: false,
        noWrap: true
    });

    setTimeout(() => {
        if (leafletMap) {
            leafletMap.invalidateSize(true);
            var southWest = leafletMap.unproject([0, 8592], leafletMap.getMaxZoom());
            var northEast = leafletMap.unproject([8192, 0], leafletMap.getMaxZoom());
            var bounds = L.latLngBounds(southWest, northEast);
            leafletMap.setMaxBounds(bounds);
        }
    }, 250);

    renderMapMarkersOnly(stations);
}

function renderMapMarkersOnly(stations = []) {
    if (!leafletMap) return;

    mapMarkersGroup.forEach(m => leafletMap.removeLayer(m));
    mapMarkersGroup = [];

    stations.forEach(st => {
        if (!st.coords) return;
        const { x, y, z } = st.coords;
        const latLng = L.latLng(y, x);

        let markerIcon = L.divIcon({
            iconSize: [32, 38],
            iconAnchor: [16, 38],
            popupAnchor: [0, -38],
            className: 'custom-leaflet-pin',
            html: `
                <div class="hover-map-pin">
                    <div class="pin-head">
                        <i class="fa-solid fa-gas-pump"></i>
                    </div>
                    <div class="pin-shadow"></div>
                </div>
            `
        });

        const marker = L.marker(latLng, { icon: markerIcon });
        marker.addTo(leafletMap);
        mapMarkersGroup.push(marker);

        let popupHtml = `
            <div class="leaflet-gas-popup">
                <div class="popup-title">${st.name || "Gasolinera"}</div>
                <div class="popup-btns">
                    <button class="btn-popup-action btn-popup-tp" onclick="tpToStation(${x}, ${y}, ${z})">📍 TP</button>
                    <button class="btn-popup-action btn-popup-edit" onclick="editStationFromMap('${st.id}')">📝 EDITAR</button>
                </div>
            </div>
        `;

        marker.bindPopup(popupHtml);
        marker.on('mouseover', function(e) {
            this.openPopup();
        });
    });
}

function tpToStation(x, y, z) {
    $.post(`https://${RESOURCE_NAME}/adminTpStation`, JSON.stringify({ coords: { x: x, y: y, z: z } }));
}

function editStationFromMap(id) {
    $("#optGasolineras").trigger("click");
    selectStation(id);
}

$(document).ready(function() {
    eventKeydown();

    // Close button on topbar
    $("#closeFuelPanelBtn").on("click", function() {
        $('.fuel-container').fadeOut(200);
        $.post(`https://${RESOURCE_NAME}/close`, JSON.stringify({}));
    });

    // Player NUI Tab Switching
    $("#tabVehicle").on("click", function() {
        $(".tab-btn").removeClass("active");
        $(this).addClass("active");
        $(".mode-section").hide();
        $("#modeVehicle").fadeIn(200);
    });

    $("#tabJerry").on("click", function() {
        $(".tab-btn").removeClass("active");
        $(this).addClass("active");
        $(".mode-section").hide();
        $("#modeJerry").fadeIn(200);
    });

    // Payment Method Selection
    $(".pay-btn:not(.pay-jerry-btn)").on("click", function() {
        $(".pay-btn:not(.pay-jerry-btn)").removeClass("active");
        $(this).addClass("active");
        selectedPaymentMethod = $(this).data("type");
    });

    $(".pay-jerry-btn").on("click", function() {
        $(".pay-jerry-btn").removeClass("active");
        $(this).addClass("active");
        selectedJerryPaymentMethod = $(this).data("type");
    });

    // Preset Buttons
    $(".btn-preset").on("click", function() {
        let amount = parseInt($(this).data("amount"));
        if (amount > maxFuel) amount = maxFuel;
        $("#name").val(amount).trigger("input");
    });

    // Buy Vehicle Refuel
    $("#btnBuyVehicle").off("click").on("click", function(){
        let val = parseInt($("#name").val());
        if(val > 0){
            $('.fuel-container').fadeOut(150); // Hide main menu immediately on click
            $.post(`https://${RESOURCE_NAME}/acceptBuy`, JSON.stringify({amount: val, paymentMethod: selectedPaymentMethod}), function(cb) {
                if(cb === 'ok') {
                    fuelSound.play();
                } else {
                    $('.fuel-container').fadeIn(150); // Re-show if error
                }
            });
        }
    });

    // Buy Jerry Can
    $("#btnBuyJerry").off("click").on("click", function(){
        $('.fuel-container').fadeOut(150);
        $.post(`https://${RESOURCE_NAME}/buyJerryCan`, JSON.stringify({paymentMethod: selectedJerryPaymentMethod}), function(cb) {
            if (cb === 'ok') {
                fuelSound.play();
            } else {
                $('.fuel-container').fadeIn(150);
            }
        });
    });

    // ADMIN MANAGEMENT EVENTS - SIDEBAR TABS
    $("#optGasolineras").on("click", function() {
        currentTab = 'gasolineras';
        $(".sidebar-opt-btn").removeClass("active");
        $(this).addClass("active");
        $("#mapView").hide();
        
        if (selectedStationId) {
            $("#emptyState").hide();
            $("#stationEditor").fadeIn(150);
        } else {
            $("#stationEditor").hide();
            $("#emptyState").fadeIn(150);
        }
    });

    $("#optMapa").on("click", function() {
        currentTab = 'mapa';
        $(".sidebar-opt-btn").removeClass("active");
        $(this).addClass("active");
        $("#stationEditor").hide();
        $("#emptyState").hide();
        $("#mapView").css("display", "block");

        setTimeout(() => {
            initMap(adminStationsList);
        }, 50);
    });

    $("#adminCloseBtn, #adminCloseDot").on("click", function() {
        $(".admin-dashboard-overlay").fadeOut(200);
        $.post(`https://${RESOURCE_NAME}/close`, JSON.stringify({}));
    });

    // REAL-TIME NAME UPDATE IN SIDEBAR AS YOU TYPE
    $("#inputStationName").on("input", function() {
        if (!selectedStationId) return;
        let newName = $(this).val() || "Gasolinera";
        
        // Update active editor title
        $("#editorTitle").html(newName.toUpperCase());
        
        // Update station in local JS array
        let st = adminStationsList.find(s => String(s.id) === String(selectedStationId));
        if (st) {
            st.name = newName;
        }
        
        // Update sidebar item text instantly
        $(`.station-item[data-id="${selectedStationId}"] .station-name`).text(newName);
    });

    $("#btnAddStation").on("click", function() {
        $.post(`https://${RESOURCE_NAME}/adminAddStationAtPos`, JSON.stringify({}), function(newStation) {
            if (newStation) {
                adminStationsList.push(newStation);
                renderStationsList(adminStationsList);
                $("#optGasolineras").trigger("click");
                selectStation(newStation.id);
            }
        });
    });

    $("#btnUseMyCoords").on("click", function() {
        $.post(`https://${RESOURCE_NAME}/adminGetMyCoords`, JSON.stringify({}), function(coords) {
            if (coords) {
                $("#inputCoordX").val(coords.x.toFixed(3));
                $("#inputCoordY").val(coords.y.toFixed(3));
                $("#inputCoordZ").val(coords.z.toFixed(3));
            }
        });
    });

    $("#btnSaveStation").on("click", function() {
        if (!selectedStationId) return;

        let stationData = {
            id: selectedStationId,
            name: $("#inputStationName").val() || "Gasolinera",
            coords: {
                x: parseFloat($("#inputCoordX").val()) || 0,
                y: parseFloat($("#inputCoordY").val()) || 0,
                z: parseFloat($("#inputCoordZ").val()) || 0
            },
            priceMultiplier: parseFloat($("#inputPriceMult").val()) || 1.0,
            blipSprite: parseInt($("#inputBlipSprite").val()) || 361,
            blipColor: parseInt($("#inputBlipColor").val()) || 1,
            blipScale: parseFloat($("#inputBlipScale").val()) || 0.7
        };

        $.post(`https://${RESOURCE_NAME}/adminSaveStation`, JSON.stringify(stationData), function(res) {
            let idx = adminStationsList.findIndex(s => String(s.id) === String(selectedStationId));
            if (idx !== -1) {
                adminStationsList[idx] = stationData;
                renderStationsList(adminStationsList);
                if (currentTab === 'mapa') {
                    renderMapMarkersOnly(adminStationsList);
                }
            }
        });
    });

    $("#btnDeleteStation").on("click", function() {
        if (!selectedStationId) return;
        let idToDelete = selectedStationId;
        $.post(`https://${RESOURCE_NAME}/adminDeleteStation`, JSON.stringify({id: idToDelete}), function(res) {
            adminStationsList = adminStationsList.filter(s => String(s.id) !== idToDelete);
            renderStationsList(adminStationsList);
            if (currentTab === 'mapa') {
                renderMapMarkersOnly(adminStationsList);
            }
            selectedStationId = null;
            $("#stationEditor").hide();
            $("#emptyState").show();
        });
    });

    $("#btnTpStation").on("click", function() {
        if (!selectedStationId) return;
        let st = adminStationsList.find(s => String(s.id) === String(selectedStationId));
        if (st && st.coords) {
            $.post(`https://${RESOURCE_NAME}/adminTpStation`, JSON.stringify({coords: st.coords}));
        }
    });
});

window.addEventListener('message', function (event) {
    let action = event.data.action;

    if (action === 'onPanel') {
        $('.fuel-container').fadeIn(200);
        $("#name").val(0);
        $("#toPay").html("0$");

        if (event.data.hasVehicle === false) {
            $("#tabJerry").trigger("click");
            $("#tabVehicle").hide();
        } else {
            $("#tabVehicle").show().trigger("click");
        }
    } else if (action === 'onAdminPanel') {
        $(".admin-dashboard-overlay").fadeIn(200);
        adminStationsList = event.data.stations || [];
        renderStationsList(adminStationsList);
        $("#optGasolineras").trigger("click");
        selectedStationId = null;
        $("#stationEditor").hide();
        $("#emptyState").show();
    } else if (action === 'offPanel') {
        fuelSound.pause();
        $('.fuel-container').fadeOut(150);
        $(".admin-dashboard-overlay").fadeOut(150);
    } else if (action === 'startRefuelProgress') {
        $('.fuel-container').hide(); // Ensure main menu is 100% hidden when refueling progress starts
        let duration = event.data.duration || 8000;
        let label = event.data.label || 'REPOSTANDO GASOLINA';
        
        $("#refuelProgressLabel").text(label.toUpperCase());
        $("#refuelProgressPercent").text("0%");
        $("#refuelProgressFill").css("width", "0%");
        $(".refuel-progress-overlay").fadeIn(150);

        let startTime = Date.now();
        if (refuelInterval) clearInterval(refuelInterval);

        refuelInterval = setInterval(() => {
            let elapsed = Date.now() - startTime;
            let pct = Math.min(100, Math.floor((elapsed / duration) * 100));
            $("#refuelProgressPercent").text(pct + "%");
            $("#refuelProgressFill").css("width", pct + "%");

            if (pct >= 100) {
                clearInterval(refuelInterval);
                refuelInterval = null;
                setTimeout(() => {
                    $(".refuel-progress-overlay").fadeOut(200);
                }, 300);
            }
        }, 40);

    } else if (action === 'stopRefuelProgress' || action === 'fuelCompleted') {
        fuelSound.pause();
        $('.fuel-container').hide();
        $(".admin-dashboard-overlay").fadeOut(150);
        if (refuelInterval) {
            clearInterval(refuelInterval);
            refuelInterval = null;
        }
        $(".refuel-progress-overlay").fadeOut(150);
    }

    if (event.data.fuel !== undefined) {
        let currentLevel = Math.round(event.data.fuel);
        maxFuel = max - currentLevel;
        $(".depotProgbar").css("height", currentLevel + "%");
        $(".newProgbar").css("height", "0%");
        $("#currentFuelPercent").html(currentLevel + "%");
    }
});

function renderStationsList(stations) {
    let $list = $("#stationsList");
    $list.empty();

    if (!stations || stations.length === 0) {
        $list.append(`<div style="color: rgba(255,255,255,0.4); font-size: 11px; padding: 8px;">No hay gasolineras</div>`);
        return;
    }

    stations.forEach((st, idx) => {
        let idStr = String(st.id || ("station_" + (idx + 1)));
        let name = st.name || ("Gasolinera #" + (idx + 1));
        let activeClass = (String(selectedStationId) === idStr) ? "active" : "";
        let $item = $(`
            <div class="station-item ${activeClass}" data-id="${idStr}">
                <span class="station-name">${name}</span>
                <div class="station-item-actions">
                    <button class="btn-icon btn-edit" title="Editar">
                        <svg xmlns="http://www.w3.org/2000/svg" width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 20h9"/><path d="M16.5 3.5a2.121 2.121 0 0 1 3 3L7 19l-4 1 1-4L16.5 3.5z"/></svg>
                    </button>
                    <button class="btn-icon btn-tp" title="Teleport">
                        <svg xmlns="http://www.w3.org/2000/svg" width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="12" y1="2" x2="12" y2="6"/><line x1="12" y1="18" x2="12" y2="12"/><line x1="18" y1="12" x2="22" y2="12"/></svg>
                    </button>
                    <button class="btn-icon btn-del" title="Eliminar">
                        <svg xmlns="http://www.w3.org/2000/svg" width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><polyline points="3 6 5 6 21 6"/><path d="M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6m3 0V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2"/><line x1="10" y1="11" x2="10" y2="17"/><line x1="14" y1="11" x2="14" y2="17"/></svg>
                    </button>
                </div>
            </div>
        `);

        $item.find(".station-name, .btn-edit").on("click", function(e) {
            e.stopPropagation();
            $("#optGasolineras").trigger("click");
            selectStation(idStr);
        });

        $item.find(".btn-tp").on("click", function(e) {
            e.stopPropagation();
            if (st.coords) {
                $.post(`https://${RESOURCE_NAME}/adminTpStation`, JSON.stringify({coords: st.coords}));
            }
        });

        $item.find(".btn-del").on("click", function(e) {
            e.stopPropagation();
            $.post(`https://${RESOURCE_NAME}/adminDeleteStation`, JSON.stringify({id: idStr}), function(res) {
                adminStationsList = adminStationsList.filter(s => String(s.id) !== idStr);
                renderStationsList(adminStationsList);
                if (currentTab === 'mapa') {
                    renderMapMarkersOnly(adminStationsList);
                }
                if (String(selectedStationId) === idStr) {
                    selectedStationId = null;
                    $("#stationEditor").hide();
                    $("#emptyState").show();
                }
            });
        });

        $list.append($item);
    });
}

function selectStation(id) {
    selectedStationId = String(id);
    $(".station-item").removeClass("active");
    $(`.station-item[data-id="${selectedStationId}"]`).addClass("active");

    let st = adminStationsList.find(s => String(s.id) === selectedStationId);
    if (!st) return;

    $("#emptyState").hide();
    $("#stationEditor").show();

    let name = st.name || ("Gasolinera #" + st.id);
    $("#editorTitle").html(name.toUpperCase());
    $("#editorIdBadge").html("ID: " + st.id);
    $("#inputStationName").val(st.name || "");
    $("#inputCoordX").val(st.coords ? st.coords.x : 0);
    $("#inputCoordY").val(st.coords ? st.coords.y : 0);
    $("#inputCoordZ").val(st.coords ? st.coords.z : 0);
    $("#inputPriceMult").val(st.priceMultiplier || 1.0);
    $("#inputBlipSprite").val(st.blipSprite || 361);
    $("#inputBlipColor").val(st.blipColor || 1);
    $("#inputBlipScale").val(st.blipScale || 0.7);
}

function eventKeydown(){
    $(document).keydown(function(event){
        var keycode = (event.keyCode ? event.keyCode : event.which);
        
        if(keycode == '118' || keycode == '27'){
            $.post(`https://${RESOURCE_NAME}/close`, JSON.stringify({}));
            $('.fuel-container').fadeOut(200);
            $(".admin-dashboard-overlay").fadeOut(200);
        }
    });

    $("#name").on("input", function() {
        let val = parseInt($(this).val());
        if (isNaN(val) || val < 0) {
            val = 0;
        }
        if (val > 100) {
            val = 100;
        }
        if (val > maxFuel) {
            val = maxFuel;
        }
        $(this).val(val);

        if (val === 0) {
            $("#toPay").html("0$");
            $(".newProgbar").css("height", "0%");
            $.post(`https://${RESOURCE_NAME}/getPrice`, JSON.stringify({amount: 0}), function(cb) {
                $("#toPay").html("0$");
            });
            return;
        }

        $(".newProgbar").css("height", val + "%");
        $.post(`https://${RESOURCE_NAME}/getPrice`, JSON.stringify({amount: val}), function(cb) {
            $("#toPay").html(cb + "$");
        });
    });
}