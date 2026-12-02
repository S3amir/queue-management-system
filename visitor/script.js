
/* GENERAL */
* {
    margin: 0;
    padding: 0;
    box-sizing: border-box;
}
body {
    font-family: Arial, sans-serif;
    background-color: #f2f5fa;
    color: #333;
}
/* HEADER */
header {
    background-color: #2455a4;
    color: white;
    text-align: center;
    padding: 30px;
}
header h1 {
    font-size: 30px;
    margin-bottom: 10px;
}
/* MAIN */
main {
    width: 85%;
    max-width: 1000px;
    margin: 35px auto;
    text-align: center;
}
h2 {
    color: #2455a4;
    margin-bottom: 20px;
}
/* SERVICES */
.services {
    display: flex;
    justify-content: center;
    gap: 20px;
    margin: 25px 0;
}
.service {
    background-color: white;
    width: 30%;
    padding: 25px 15px;
    border-radius: 10px;
    cursor: pointer;
    border: 2px solid transparent;
    transition: 0.3s;
}
.service:hover {
    transform: translateY(-5px);
    border-color: #2455a4;
}
.service.selected {
    background-color: #e5efff;
    border-color: #2455a4;
}
.service h3 {
    color: #2455a4;
    margin-bottom: 12px;
}
.service p {
    color: #777;
    font-size: 14px;
}
/* BUTTON */
button {
    background-color: #2455a4;
    color: white;
    padding: 14px 30px;
    border: none;
    border-radius: 8px;
    font-size: 16px;
    cursor: pointer;
    margin: 15px 0;
    transition: 0.3s;
}
button:hover:not(:disabled) {
    background-color: #173c78;
}
button:disabled {
    background-color: #9caec8;
    cursor: not-allowed;
}
/* TICKET */
.ticket {
    background-color: white;
    padding: 30px;
    margin: 30px auto;
    max-width: 500px;
    border-radius: 12px;
    box-shadow: 0 3px 12px rgba(0,0,0,0.08);
}
.ticket h2 {
    margin-bottom: 20px;
}
#ticketNumber {
    color: #2455a4;
    font-size: 40px;
    font-weight: bold;
    margin: 15px;
}
#serviceName {
    color: #666;
    margin-bottom: 15px;
}
#status {
    color: #e69b17;
    font-weight: bold;
}
/* INFORMATION */
.information {
    margin-top: 40px;
}
.info-box {
    display: flex;
    justify-content: center;
    gap: 20px;
}
.info-box div {
    background-color: white;
    width: 50%;
    padding: 25px;
    border-radius: 10px;
    box-shadow: 0 3px 12px rgba(0,0,0,0.06);
}
.info-box p {
    color: #777;
    margin-bottom: 15px;
}
.info-box h3 {
    color: #2455a4;
    font-size: 28px;
}
/* FOOTER */
footer {
    background-color: #2455a4;
    color: white;
    text-align: center;
    padding: 20px;
    margin-top: 50px;
}
/* RESPONSIVE */
@media (max-width: 650px) {
    main {
        width: 92%;
    }
    .services {
        flex-direction: column;
    }
    .service {
        width: 100%;
    }
    .info-box {
        flex-direction: column;
    }
    .info-box div {
        width: 100%;
    }
}
