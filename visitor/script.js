// VARIABLES
let selectedService = "";
let ticketCounter = {
    A: 0,
    B: 0,
    C: 0
};
// NOMS DES SERVICES
let services = {
    A: "Information",
    B: "Paiement",
    C: "Inscription"
};
// SELECTION DU SERVICE
function selectService(service, element) {
    selectedService = service;
    // Retirer la classe selected des autres cartes
    let cards = document.querySelectorAll(".service");
    cards.forEach(function(card) {
        card.classList.remove("selected");
    });
    // Ajouter selected à la carte choisie
    element.classList.add("selected");
    // Activer le bouton
    document.getElementById("ticketButton").disabled = false;
}
// GENERATION DU TICKET
function generateTicket() {
    if (selectedService === "") {
        alert("Veuillez choisir un service !");
        return;
    }
    // Incrémenter le compteur
    ticketCounter[selectedService]++;
    // Créer le numéro
    let number = ticketCounter[selectedService];
    let ticket = selectedService +
                 String(number).padStart(3, "0");
    // Afficher le ticket
    document.getElementById("ticketNumber").textContent = ticket;

    // Afficher le nom du service
    document.getElementById("serviceName").textContent =
        services[selectedService];
    // Afficher le statut
    document.getElementById("status").textContent = "En attente";
    // Mettre à jour les personnes en attente
    document.getElementById("waitingCount").textContent =
        number;
    // Désactiver le bouton après génération
    document.getElementById("ticketButton").disabled = true;
    alert("Votre ticket est : " + ticket);
}

