import React from 'react';

export const ButtonGhost: React.FC<{ children: React.ReactNode }> = ({
  children,
}) => (
  <button
    style={{
      backgroundColor: 'transparent',
      color: '#0066cc',
      border: '2px solid #0066cc',
      padding: '8px 18px',
      borderRadius: '4px',
      cursor: 'pointer',
      fontWeight: '600',
    }}
  >
    {children}
  </button>
);
