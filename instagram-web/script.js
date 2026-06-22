const API_BASE = '/api';
const POLL_INTERVAL = 3000; // 3 seconds

let currentUserPhone = null;
let currentChatContact = null;
let pollIntervalId = null;

// Initialization
document.addEventListener('DOMContentLoaded', () => {
    checkLogin();
});

function checkLogin() {
    const phone = localStorage.getItem('instagram_web_phone');
    if (phone) {
        currentUserPhone = phone;
        document.getElementById('login-overlay').style.display = 'none';
        document.getElementById('app-container').style.display = 'flex';
        document.getElementById('my-username').textContent = `User: ${phone}`;
        startPolling();
    } else {
        document.getElementById('login-overlay').style.display = 'flex';
        document.getElementById('app-container').style.display = 'none';
    }
}

function login() {
    const phoneInput = document.getElementById('login-phone');
    const phone = phoneInput.value.trim();
    if (phone.length < 10) {
        alert("Please enter a valid phone number (min 10 digits)");
        return;
    }
    // Simple "login" by storing phone locally. 
    // In a real app, we'd verify OTP here.
    localStorage.setItem('instagram_web_phone', phone);
    location.reload();
}

function logout() {
    localStorage.removeItem('instagram_web_phone');
    location.reload();
}

function startPolling() {
    fetchConversations();
    pollIntervalId = setInterval(() => {
        fetchConversations();
        if (currentChatContact) {
            fetchMessages(currentChatContact);
        }
    }, POLL_INTERVAL);
}

// Sidebar: Fetch Conversations
async function fetchConversations() {
    try {
        const response = await fetch(`${API_BASE}/conversations?phone=${currentUserPhone}&platform=instagram`);
        const data = await response.json();

        if (data.success) {
            renderConversations(data.conversations);
        }
    } catch (e) {
        console.error("Error fetching conversations:", e);
    }
}

function renderConversations(conversations) {
    const list = document.getElementById('conversations-list');
    // Store current scroll position if needed, or just simple re-render
    // For smoother UX, we should diff, but simple innerHTML replace is okay for MVP

    let html = '';
    conversations.forEach((conv, index) => {
        const isActive = currentChatContact === conv.contact_phone ? 'active' : '';
        const name = conv.contact_name || conv.contact_phone;
        const time = new Date(conv.last_message_time).toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' });

        // Generate a slightly different avatar placeholder background for variety
        const randomAvId = (conv.contact_phone.length + index) % 70;
        const avatarUrl = `https://i.pravatar.cc/150?img=${randomAvId}`;

        html += `
            <div class="conversation-item ${isActive}" onclick="openChat('${conv.contact_phone}', '${name}')" style="animation-delay: ${index * 0.05}s">
                <div class="avatar"><div class="avatar-img" style="background-image: url('${avatarUrl}')"></div></div>
                <div class="conv-info">
                    <div class="conv-name">${name}</div>
                    <div class="conv-last-msg">${conv.last_message || 'Image'} · ${time}</div>
                </div>
            </div>
        `;
    });

    // Only update if changed to avoid flicker (simplistic check could be added)
    // For now, simple replace
    if (list.innerHTML !== html) {
        // Note: this might kill click events if clicking exactly when it updates.
        // A better approach depends on requirements, but this is standard simpler polling.
        // To avoid replacing active element, we could check.
        list.innerHTML = html;
    }

    if (conversations.length === 0) {
        list.innerHTML = '<div style="padding:20px; text-align:center; color:#999;">No conversations yet</div>';
    }
}

// Chat Area
function openChat(contactPhone, contactName) {
    currentChatContact = contactPhone;

    // Update active chat UI
    document.getElementById('empty-state').style.display = 'none';
    document.getElementById('active-chat').style.display = 'flex';
    document.getElementById('chat-user-name').textContent = contactName || contactPhone;

    // Add dynamic avatar to header
    const randomAvId = contactPhone.length % 70;
    const headerAvatar = document.querySelector('.user-avatar-small');
    if (headerAvatar) {
        headerAvatar.style.backgroundImage = `url('https://i.pravatar.cc/150?img=${randomAvId}')`;
    }

    // Clear current messages
    document.getElementById('messages-container').innerHTML = '<div style="text-align:center; padding:20px;">Loading...</div>';

    // Fetch immediately
    fetchMessages(contactPhone);

    // Highlight in sidebar immediately
    fetchConversations();
}

async function fetchMessages(contactPhone) {
    if (!contactPhone) return;

    try {
        const response = await fetch(`${API_BASE}/messages?sender=${currentUserPhone}&receiver=${contactPhone}&platform=instagram`);
        const data = await response.json();

        if (data.success) {
            renderMessages(data.messages);
        }
    } catch (e) {
        console.error("Error fetching messages:", e);
    }
}

function renderMessages(messages) {
    const container = document.getElementById('messages-container');

    // TODO: Smarter diffing. For now, we rebuild. 
    // To prevent scrolling up, only scroll to bottom if we were already at bottom or it's first load.

    const wasAtBottom = container.scrollHeight - container.scrollTop === container.clientHeight;

    let html = '';
    messages.forEach((msg, index) => {
        const type = msg.sender === currentUserPhone ? 'sent' : 'received';
        const delay = Math.min(index * 0.05, 0.5); // Staggered animation
        const date = msg.timestamp ? new Date(msg.timestamp) : new Date();
        const time = date.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' });

        html += `
            <div class="message ${type}" style="animation-delay: ${delay}s">
                ${msg.text ? `<div>${msg.text}</div>` : ''}
                ${msg.image ? `<img src="${msg.image}" alt="Image">` : ''}
                <div class="message-time">${time}</div>
            </div>
        `;
    });

    if (container.innerHTML !== html) {
        container.innerHTML = html;
        // Scroll to bottom
        container.scrollTop = container.scrollHeight;
    }
}

// Sending Messages
async function sendMessage() {
    const input = document.getElementById('message-input');
    const text = input.value.trim();

    if (!text && !currentChatContact) return;

    // Optimistic UI update (optional, skipping for simplicity/reliability first)
    input.value = '';

    try {
        const payload = {
            sender: currentUserPhone,
            receiver: currentChatContact,
            text: text,
            platform: 'instagram'
        };

        const response = await fetch(`${API_BASE}/messages`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify(payload)
        });

        const data = await response.json();
        if (data.success) {
            fetchMessages(currentChatContact);
            fetchConversations(); // Update sidebar last message
        } else {
            alert('Failed to send: ' + data.message);
        }
    } catch (e) {
        console.error("Error sending message:", e);
        alert("Error sending message");
    }
}

function handleKeyPress(event) {
    if (event.key === 'Enter') {
        sendMessage();
    }
}

function showNewMessageDialog() {
    const contact = prompt("Enter phone number to message:");
    if (contact) {
        openChat(contact, contact);
    }
}
