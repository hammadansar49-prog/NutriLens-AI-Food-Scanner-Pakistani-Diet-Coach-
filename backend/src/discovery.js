import dgram from 'node:dgram';

// Lets the phone find this laptop on any Wi-Fi without typing its address:
// the app broadcasts NUTRILENS_DISCOVER on UDP 41234 and we answer with our port.
export const DISCOVERY_PORT = 41234;

export function startDiscovery(apiPort) {
  const sock = dgram.createSocket({ type: 'udp4', reuseAddr: true });
  sock.on('message', (msg, from) => {
    if (msg.toString().trim() === 'NUTRILENS_DISCOVER') sock.send(`NUTRILENS_HERE ${apiPort}`, from.port, from.address);
  });
  sock.on('error', (e) => console.warn(`Discovery off: ${e.message}`));
  sock.bind(DISCOVERY_PORT, () => console.log(`Phones on the same Wi-Fi can find this API (UDP ${DISCOVERY_PORT})`));
  return sock;
}
