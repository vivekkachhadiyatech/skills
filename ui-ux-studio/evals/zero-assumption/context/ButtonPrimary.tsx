import React from 'react';

export const ButtonPrimary: React.FC<{ children: React.ReactNode }> = ({
  children,
}) => (
  <button
    style={{
      backgroundColor: '#0066cc',
      color: '#ffffff',
      border: 'none',
      padding: '10px 20px',
      borderRadius: '4px',
      cursor: 'pointer',
      fontWeight: '600',
    }}
  >
    {children}
  </button>
);
