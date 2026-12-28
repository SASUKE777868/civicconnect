import { useEffect, useMemo, useRef, useState, type FormEvent } from 'react';
import { ArrowUpRight, RotateCcw, Send, Sparkles, X } from 'lucide-react';
import type { Issue, Page } from '../types/civic';

type ChatMessage = {
  id: string;
  role: 'assistant' | 'user';
  text: string;
  prompts?: string[];
  actionPage?: Page;
  actionLabel?: string;
};

const DEFAULT_PROMPTS = [
  'Summarize open critical issues',
  'Which ward has the most complaints?',
  'How do citizens track a ticket?',
  'Emergency municipal helplines',
];

function buildAiReply(
  query: string,
  rows: Issue[],
): Omit<ChatMessage, 'id' | 'role'> {
  const q = query.toLowerCase();
  const total = rows.length;
  const openRows = rows.filter((r) => r.status !== 'Resolved' && r.status !== 'Confirmed');
  const resolvedRows = rows.filter((r) => r.status === 'Resolved' || r.status === 'Confirmed');
  const criticalRows = openRows.filter((r) => r.priority === 'Critical' || r.priority === 'High');

  if (q.includes('critical') || q.includes('urgent') || q.includes('summary') || q.includes('summarize')) {
    const topTitles = criticalRows
      .slice(0, 3)
      .map((r) => `• ${r.id.slice(0, 12)} — ${r.title} (${r.ward})`)
      .join('\n');
    return {
      text:
        `Live Snapshot: ${total} total tickets (${openRows.length} active, ${resolvedRows.length} resolved, ${criticalRows.length} high/critical).\n` +
        (topTitles ? `\nTop priority items:\n${topTitles}` : '\nNo critical backlog right now.'),
      prompts: ['Which ward has the most complaints?', 'Open GIS Performance'],
      actionPage: 'Overview',
      actionLabel: 'View Dashboard',
    };
  }

  if (q.includes('ward') || q.includes('hotspot') || q.includes('most')) {
    const counts = new Map<string, number>();
    for (const r of openRows) {
      const w = r.ward || 'Unassigned Ward';
      counts.set(w, (counts.get(w) ?? 0) + 1);
    }
    const sorted = [...counts.entries()].sort((a, b) => b[1] - a[1]).slice(0, 3);
    const lines = sorted.map(([w, c], idx) => `${idx + 1}. ${w} — ${c} active`).join('\n');
    return {
      text:
        sorted.length > 0
          ? `Top active wards right now:\n${lines}\n\nInspect live pins and heat clusters on the GIS map.`
          : 'All wards are currently clear of active complaints.',
      prompts: ['Summarize open critical issues', 'How do citizens track a ticket?'],
      actionPage: 'GIS Performance',
      actionLabel: 'Open GIS Map',
    };
  }

  if (q.includes('track') || q.includes('ticket') || q.includes('status') || q.includes('link')) {
    return {
      text:
        'Citizens receive a MUNI-KA-TKT e-ticket with a direct tracking link (?track=<complaintId>). ' +
        'You can paste any Tracking ID or MUNI-KA-TKT prefix in Track Complaint to see live Firestore status and evidence photos.',
      prompts: ['Summarize open critical issues', 'Emergency municipal helplines'],
      actionPage: 'Track Complaint',
      actionLabel: 'Open Tracker',
    };
  }

  if (q.includes('helpline') || q.includes('emergency') || q.includes('contact')) {
    return {
      text:
        'Municipal Emergency Helplines:\n' +
        '• Civic Grievance Cell: 1913\n' +
        '• Emergency Response: 112\n' +
        '• Water & Drainage Desk: 1916\n' +
        '• Street Light Maintenance: 1912',
      prompts: ['How do citizens track a ticket?', 'Summarize open critical issues'],
    };
  }

  return {
    text:
      `CivicAI analyzed "${query}" across ${total} live tickets (${openRows.length} open). ` +
      'Ask for a critical issue summary, top ward hotspots, ticket tracking steps, or emergency helplines.',
    prompts: DEFAULT_PROMPTS,
  };
}

export default function AiChatPanel({
  open,
  onClose,
  onToggle,
  rows,
  onNavigate,
}: {
  open: boolean;
  onClose: () => void;
  onToggle: () => void;
  rows: Issue[];
  onNavigate: (page: Page) => void;
}) {
  const [messages, setMessages] = useState<ChatMessage[]>(() => [
    {
      id: 'welcome',
      role: 'assistant',
      text: 'CivicAI Command Assistant ready. Pick a quick prompt below or ask about live complaints, wards, or ticket tracking.',
      prompts: DEFAULT_PROMPTS,
    },
  ]);
  const [input, setInput] = useState('');
  const listRef = useRef<HTMLDivElement | null>(null);
  const msgSeqRef = useRef(0);

  const activeCount = useMemo(
    () => rows.filter((r) => r.status !== 'Resolved' && r.status !== 'Confirmed').length,
    [rows],
  );

  useEffect(() => {
    if (open && listRef.current) {
      listRef.current.scrollTop = listRef.current.scrollHeight;
    }
  }, [messages, open]);

  const sendPrompt = (raw: string) => {
    const clean = raw.trim();
    if (!clean) return;
    const userMsg: ChatMessage = {
      id: `u_${++msgSeqRef.current}`,
      role: 'user',
      text: clean,
    };
    const reply = buildAiReply(clean, rows);
    const botMsg: ChatMessage = {
      id: `a_${++msgSeqRef.current}`,
      role: 'assistant',
      ...reply,
    };
    setMessages((prev) => [...prev, userMsg, botMsg]);
    setInput('');
  };

  const handleSubmit = (e: FormEvent) => {
    e.preventDefault();
    sendPrompt(input);
  };

  const handleReset = () => {
    setMessages([
      {
        id: 'welcome_reset',
        role: 'assistant',
        text: `Assistant reset. Tracking ${rows.length} total tickets (${activeCount} active). Choose a prompt below.`,
        prompts: DEFAULT_PROMPTS,
      },
    ]);
  };

  return (
    <>
      {!open && (
        <button
          type="button"
          className="ai-fab"
          onClick={onToggle}
          title="Open CivicAI Assistant"
          aria-label="Open CivicAI Assistant"
        >
          <img src="/ai-orb.png" alt="" className="ai-fab-orb" />
          <span>CivicAI</span>
          <Sparkles size={13} />
        </button>
      )}

      {open && (
        <aside className="ai-compact-panel" aria-label="CivicAI Assistant Panel">
          <header className="ai-compact-head">
            <div className="ai-compact-brand">
              <img src="/ai-orb.png" alt="CivicAI" className="ai-compact-orb" />
              <div>
                <strong>CivicAI Assistant</strong>
                <span>
                  <i /> {activeCount} active tickets synced
                </span>
              </div>
            </div>
            <div className="ai-compact-head-actions">
              <button type="button" onClick={handleReset} title="Reset chat" aria-label="Reset chat">
                <RotateCcw size={14} />
              </button>
              <button type="button" onClick={onClose} title="Close assistant" aria-label="Close assistant">
                <X size={15} />
              </button>
            </div>
          </header>

          <div className="ai-compact-messages" ref={listRef}>
            {messages.map((m) => (
              <div key={m.id} className={`ai-msg ${m.role}`}>
                <div className="ai-msg-bubble">{m.text}</div>
                {m.actionPage && m.actionLabel && (
                  <button
                    type="button"
                    className="ai-msg-action"
                    onClick={() => {
                      onNavigate(m.actionPage!);
                      onClose();
                    }}
                  >
                    {m.actionLabel} <ArrowUpRight size={12} />
                  </button>
                )}
                {m.prompts && m.prompts.length > 0 && (
                  <div className="ai-prompt-row">
                    {m.prompts.map((p) => (
                      <button
                        key={p}
                        type="button"
                        className="ai-prompt-chip"
                        onClick={() => sendPrompt(p)}
                      >
                        {p}
                      </button>
                    ))}
                  </div>
                )}
              </div>
            ))}
          </div>

          <form className="ai-compact-composer" onSubmit={handleSubmit}>
            <input
              type="text"
              value={input}
              onChange={(e) => setInput(e.target.value)}
              placeholder="Ask CivicAI about tickets, wards, or SLAs..."
              maxLength={300}
            />
            <button type="submit" disabled={!input.trim()} aria-label="Send message">
              <Send size={14} />
            </button>
          </form>
        </aside>
      )}
    </>
  );
}
