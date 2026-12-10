import './LoadingSpinner.css';

/**
 * Reusable LoadingSpinner component
 *
 * @param {Object} props
 * @param {'sm'|'md'|'lg'} [props.size='md'] - Visual spinner size
 * @param {string} [props.label='Loading...'] - Accessible label
 * @param {boolean} [props.showLabel=true]
 * @param {string} [props.className='']
 */
export function LoadingSpinner({
  size = 'md',
  label = 'Loading...',
  showLabel = true,
  className = '',
}) {
  const validSize = size === 'sm' || size === 'lg' ? size : 'md';

  return (
    <div
      role="status"
      aria-live="polite"
      className={`spinner-container spinner-container-${validSize} ${className}`.trim()}
    >
      <div className={`spinner-circle spinner-circle-${validSize}`} aria-hidden="true" />
      {showLabel && <span className="spinner-text">{label}</span>}
      <span className="spinner-sr-only">{label}</span>
    </div>
  );
}

export default LoadingSpinner;
