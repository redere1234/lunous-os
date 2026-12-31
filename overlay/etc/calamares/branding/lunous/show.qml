import QtQuick 2.0;
import calamares.slideshow 1.0;
Presentation {
    id: presentation
    // dark backdrop so no white frame shows around the slides
    Rectangle { anchors.fill: parent; color: "#0d0a16"; z: -1 }
    function nextSlide() { presentation.goToNextSlide(); }
    Timer { id: advanceTimer; interval: 8000; running: presentation.activatedInCalamares; repeat: true; onTriggered: nextSlide() }
    Slide {
        Rectangle { anchors.fill: parent; color: "#0d0a16" }
        Image { source: "slide1.png"; width: 800; height: 440; fillMode: Image.PreserveAspectFit; anchors.centerIn: parent }
    }
    Slide {
        Rectangle { anchors.fill: parent; color: "#0d0a16" }
        Text { anchors.centerIn: parent; color: "#ece6ff"; font.pixelSize: 22; horizontalAlignment: Text.AlignHCenter
               text: "Tecla Super: lanzador de aplicaciones<br/>Super + Enter: terminal<br/>Clic derecho en el escritorio: menú<br/>Alt + Shift: cambiar teclado (latam / us)" }
    }
    function onActivate() { }
    function onLeave() { }
}
