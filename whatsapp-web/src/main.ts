import './style.css'

// API base: always use relative /api (Vite proxy forwards to localhost:5000 in dev,
// Flask serves it directly in production)
const API_BASE = '/api';

// Helper to normalize phone number
function normalizePhone(phone: string): string {
  const cleaned = phone.replace(/[^\d]/g, '');
  if (cleaned.length === 10) {
    return '91' + cleaned;
  }
  return cleaned;
}

const CONTACT_NAMES_KEY = 'wa_contact_names';

function getContactNames(): Record<string, string> {
  try {
    const raw = localStorage.getItem(CONTACT_NAMES_KEY);
    return raw ? JSON.parse(raw) : {};
  } catch {
    return {};
  }
}

function setContactName(phone: string, name: string) {
  const names = getContactNames();
  name = name.trim();
  if (name) names[phone] = name;
  else delete names[phone];
  localStorage.setItem(CONTACT_NAMES_KEY, JSON.stringify(names));
}

function formatPhoneDisplay(phone: string): string {
  if (!phone) return '';
  const p = phone.replace(/\D/g, '');
  if (p.length >= 10) {
    const match = p.match(/^(\d{1,3})(\d{5})(\d+)$/);
    return match ? '+' + match[1] + ' ' + match[2] + ' ' + match[3] : '+' + p;
  }
  return '+' + p || phone;
}

/** Display name for a contact: saved name or formatted number. */
function getContactName(phone: string): string {
  const names = getContactNames();
  const name = names[phone]?.trim();
  return name || formatPhoneDisplay(phone);
}

function escapeHtml(text: string): string {
  const div = document.createElement('div');
  div.textContent = text;
  return div.innerHTML;
}

// State
let currentUser = normalizePhone(localStorage.getItem('phone') || '');
let activeReceiver = '';
let messages: any[] = [];
let chats: string[] = [];
let pollingInterval: any = null;
let chatPollingInterval: any = null;

// DOM Elements
const loginScreen = document.getElementById('login-screen') as HTMLDivElement;
const mainContainer = document.getElementById('main-container') as HTMLDivElement;
const welcomeScreen = document.getElementById('welcome-screen') as HTMLDivElement;
const activeChat = document.getElementById('active-chat') as HTMLDivElement;

const phoneInput = document.getElementById('phone-input') as HTMLInputElement;
const loginBtn = document.getElementById('login-btn') as HTMLButtonElement;
const logoutBtnPremium = document.getElementById('logout-btn-premium') as HTMLButtonElement;
const logoutBtnSidebar = document.getElementById('logout-btn-sidebar') as HTMLButtonElement;
const messageInput = document.getElementById('message-input') as HTMLInputElement;
const sendBtn = document.getElementById('send-btn') as HTMLButtonElement;
const messageContainer = document.getElementById('message-container') as HTMLDivElement;
const receiverInput = document.getElementById('receiver-input') as HTMLInputElement;
const activeChatName = document.getElementById('active-chat-name') as HTMLHeadingElement;
const userAvatar = document.getElementById('current-user-avatar') as HTMLDivElement;
const chatList = document.getElementById('chat-list') as HTMLDivElement;

// New Chat Modal Elements
const newChatBtn = document.getElementById('new-chat-btn') as HTMLButtonElement;
const newChatModal = document.getElementById('new-chat-modal') as HTMLDivElement;
const closeModal = document.getElementById('close-modal') as HTMLSpanElement;
const newContactInput = document.getElementById('new-contact-input') as HTMLInputElement;
const startNewChatBtn = document.getElementById('start-new-chat-btn') as HTMLButtonElement;

// Info Panel Elements
const infoPanel = document.getElementById('info-panel') as HTMLDivElement;
const chatInfoTrigger = document.getElementById('chat-info-trigger') as HTMLDivElement;
const closeInfoBtn = document.getElementById('close-info-btn') as HTMLButtonElement;
const infoName = document.getElementById('info-name') as HTMLHeadingElement;
const infoPhone = document.getElementById('info-phone') as HTMLParagraphElement;
const infoAvatar = document.getElementById('info-avatar') as HTMLDivElement;
const infoNameInput = document.getElementById('info-name-input') as HTMLInputElement;
const infoNameSaveBtn = document.getElementById('info-name-save-btn') as HTMLButtonElement;
const syncStatus = document.getElementById('sync-status') as HTMLDivElement;

// Profile Drawer Elements
const profilePanel = document.getElementById('profile-panel') as HTMLDivElement;
const closeProfileBtn = document.getElementById('close-profile-btn') as HTMLButtonElement;
const profileAvatarDisplay = document.getElementById('profile-avatar-display') as HTMLDivElement;

// Init
if (currentUser) {
  showChat();
}

// Event Listeners
loginBtn.addEventListener('click', login);
logoutBtnPremium.addEventListener('click', logout);
logoutBtnSidebar.addEventListener('click', logout);
sendBtn.addEventListener('click', sendMessage);
messageInput.addEventListener('keypress', (e) => {
  if (e.key === 'Enter') sendMessage();
});

receiverInput.addEventListener('input', () => {
  const filter = receiverInput.value.toLowerCase();
  const items = chatList.getElementsByClassName('chat-item');
  Array.from(items).forEach((item: any) => {
    const text = item.textContent.toLowerCase();
    item.style.display = text.includes(filter) ? 'flex' : 'none';
  });
});

receiverInput.addEventListener('keypress', (e) => {
  if (e.key === 'Enter') {
    const target = normalizePhone(receiverInput.value.trim());
    if (target && target !== currentUser && target.length >= 10) {
      selectChat(target);
      receiverInput.value = '';
    }
  }
});

// Modal Listeners
newChatBtn.addEventListener('click', () => {
  newChatModal.style.display = 'flex';
  newContactInput.focus();
});

closeModal.addEventListener('click', () => {
  newChatModal.style.display = 'none';
});

window.addEventListener('click', (e) => {
  if (e.target === newChatModal) newChatModal.style.display = 'none';
});

startNewChatBtn.addEventListener('click', () => {
  const target = normalizePhone(newContactInput.value.trim());
  if (target && target !== currentUser) {
    selectChat(target);
    newChatModal.style.display = 'none';
    newContactInput.value = '';
  }
});

// Info Panel Listeners
chatInfoTrigger.addEventListener('click', () => {
  infoName.textContent = getContactName(activeReceiver);
  infoPhone.textContent = formatPhoneDisplay(activeReceiver);
  infoAvatar.textContent = activeReceiver.slice(-2);
  if (infoNameInput) infoNameInput.value = getContactNames()[activeReceiver] || '';
  infoPanel.style.display = 'flex';
});

closeInfoBtn.addEventListener('click', () => {
  infoPanel.style.display = 'none';
});

if (infoNameSaveBtn && infoNameInput) {
  infoNameSaveBtn.addEventListener('click', () => {
    const name = infoNameInput.value.trim();
    setContactName(activeReceiver, name);
    infoName.textContent = getContactName(activeReceiver);
    renderChatList();
    activeChatName.textContent = getContactName(activeReceiver);
  });
  infoNameInput.addEventListener('keypress', (e) => {
    if (e.key === 'Enter') infoNameSaveBtn.click();
  });
}

// Profile Drawer Listeners
userAvatar.addEventListener('click', () => {
  profileAvatarDisplay.textContent = currentUser.slice(-2) || 'U';
  profilePanel.style.display = 'flex';
});

closeProfileBtn.addEventListener('click', () => {
  profilePanel.style.display = 'none';
});

async function login() {
  const phone = normalizePhone(phoneInput.value.trim());
  if (!phone || phone.length < 10) return;

  currentUser = phone;
  localStorage.setItem('phone', phone);
  showChat();
}

function showChat() {
  loginScreen.style.display = 'none';
  mainContainer.style.display = 'flex';
  userAvatar.textContent = currentUser.slice(-2) || 'U';
  fetchChats();
  chatPollingInterval = setInterval(fetchChats, 5000);
}

function logout() {
  currentUser = '';
  localStorage.removeItem('phone');
  loginScreen.style.display = 'flex';
  mainContainer.style.display = 'none';
  infoPanel.style.display = 'none';
  profilePanel.style.display = 'none';
  stopPolling();
  if (chatPollingInterval) clearInterval(chatPollingInterval);
}

let contactDetails: Record<string, any> = {};

async function fetchChats() {
  if (!currentUser) return;

  // Show syncing state
  syncStatus.innerHTML = '<i class="fas fa-sync fa-spin"></i>';
  syncStatus.style.color = '#8696a0';

  try {
    const res = await fetch(`${API_BASE}/conversations?phone=${currentUser}&platform=whatsapp`);
    const data = await res.json();
    if (data.success) {
      const newChats: string[] = [];
      const newContactDetails: Record<string, any> = {};

      data.conversations.forEach((conv: any) => {
        const phone = conv.contact_phone;
        newChats.push(phone);
        newContactDetails[phone] = {
          timestamp: conv.last_message_time,
          text: conv.last_message,
          displayName: conv.contact_name || formatPhoneDisplay(phone)
        };
      });

      // Keep activeReceiver in the list even if no messages yet
      if (activeReceiver && !newContactDetails[activeReceiver]) {
        newChats.push(activeReceiver);
      }

      contactDetails = newContactDetails; // Update global map
      chats = newChats;
      renderChatList();

      // Success sync
      setTimeout(() => {
        syncStatus.innerHTML = '<i class="fas fa-check-circle"></i>';
        syncStatus.style.color = '#25d366';
      }, 500);
    }
  } catch (err) {
    console.error('Fetch chats error:', err);
    syncStatus.innerHTML = '<i class="fas fa-exclamation-circle"></i>';
    syncStatus.style.color = '#ea0038';
  }
}

function renderChatList() {
  chatList.innerHTML = '';
  if (chats.length === 0) {
    chatList.innerHTML = '<div style="padding: 40px 20px; text-align: center; color: #8696a0;"><i class="fas fa-comments" style="font-size: 40px; margin-bottom: 15px; display: block; opacity: 0.3;"></i>No chats yet.<br/>Click the + button to start one!</div>';
    return;
  }

  chats.forEach(contact => {
    // contact is a string (phone number) here
    const div = document.createElement('div');
    div.className = `chat-item ${contact === activeReceiver ? 'active' : ''}`;

    const lastMessage = contactDetails[contact];

    // Use the pre-calculated display name from fetchChats
    const displayName = lastMessage?.displayName || getContactName(contact);

    const lastMessageText = lastMessage ? (lastMessage.text || (lastMessage.image ? 'Image' : '')) : 'No messages yet';
    const timeString = lastMessage ? new Date(lastMessage.timestamp).toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' }) : '';

    div.innerHTML = `
      <div class="contact-avatar">${contact.slice(-2)}</div>
      <div class="chat-item-content">
        <div class="chat-item-header">
          <h4>${escapeHtml(displayName)}</h4>
          <span class="chat-item-time">${timeString}</span>
        </div>
        <div class="chat-item-footer">
          <p>${escapeHtml(lastMessageText)}</p>
        </div>
      </div>
    `;
    div.onclick = () => selectChat(contact);
    chatList.appendChild(div);
  });
}

function selectChat(contact: string) {
  if (activeReceiver === contact) return;

  activeReceiver = contact;
  welcomeScreen.style.display = 'none';
  activeChat.style.display = 'flex';
  activeChatName.textContent = getContactName(contact);

  const avatar = document.getElementById('active-chat-avatar');
  if (avatar) avatar.textContent = contact.slice(-2);

  infoPanel.style.display = 'none'; // Close info panel on chat change

  messages = []; // Clear current messages
  renderMessages();
  fetchMessages();
  startPolling();
  renderChatList(); // Update highlight
}

async function fetchMessages() {
  if (!currentUser || !activeReceiver) return;

  try {
    const res = await fetch(`${API_BASE}/messages?sender=${currentUser}&receiver=${activeReceiver}&platform=whatsapp`);
    const data = await res.json();

    if (data.success) {
      const newMessages = data.messages;
      if (newMessages.length !== messages.length) {
        messages = newMessages;
        renderMessages();
      }
    }
  } catch (err) {
    console.error('Fetch error:', err);
  }
}

function renderMessages() {
  messageContainer.innerHTML = '';
  if (messages.length === 0) {
    messageContainer.innerHTML = '<div style="text-align: center; color: #8696a0; margin-top: 50px; background: rgba(255,255,255,0.7); padding: 10px 20px; border-radius: 20px; align-self: center; box-shadow: 0 1px 1px rgba(0,0,0,0.1);">🔒 Messages are end-to-end encrypted.</div>';
    return;
  }

  messages.forEach(msg => {
    const div = document.createElement('div');
    const isMe = msg.sender === currentUser;
    div.className = `message ${isMe ? 'me' : 'other'}`;

    const timeString = msg.timestamp ? new Date(msg.timestamp).toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' }) : '';
    // Use sender_name from message if available, otherwise fallback to contact list
    const senderName = msg.sender_name || getContactName(msg.sender);
    const senderLabel = isMe ? `You (${senderName})` : senderName;

    // Build message content with optional image
    let messageContent = '';

    // Add image if present
    if (msg.image) {
      const imageUrl = msg.image.startsWith('http') ? msg.image : `${API_BASE.replace('/api', '')}${msg.image}`;
      messageContent += `<div class="message-image"><img src="${imageUrl}" alt="Attachment" style="max-width: 300px; max-height: 300px; border-radius: 8px; cursor: pointer;" onclick="window.open('${imageUrl}', '_blank')"/></div>`;
    }

    // Add text if present
    if (msg.text) {
      messageContent += `<div class="message-text">${msg.text}</div>`;
    }

    div.innerHTML = `
      <div class="message-sender-label">${escapeHtml(senderLabel)}</div>
      ${messageContent}
      <div class="message-footer">
        <span class="message-time">${timeString}</span>
        ${isMe ? '<span class="message-status"><i class="fas fa-check-double"></i></span>' : ''}
      </div>
    `;
    messageContainer.appendChild(div);
  });

  messageContainer.scrollTop = messageContainer.scrollHeight;
}

async function sendMessage() {
  const text = messageInput.value.trim();
  if (!text || !activeReceiver) return;

  messageInput.value = '';

  try {
    const res = await fetch(`${API_BASE}/messages`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        sender: currentUser,
        receiver: activeReceiver,
        text: text
      })
    });

    const data = await res.json();
    if (data.success) {
      fetchMessages();
      fetchChats();
    }
  } catch (err) {
    console.error('Send error:', err);
  }
}

function startPolling() {
  stopPolling();
  pollingInterval = setInterval(fetchMessages, 3000);
}

function stopPolling() {
  if (pollingInterval) {
    clearInterval(pollingInterval);
    pollingInterval = null;
  }
}
