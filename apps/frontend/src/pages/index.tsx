export default function Home() {
  return (
    <div style={{ padding: '2rem', fontFamily: 'sans-serif' }}>
      <h1>Sister Service Dashboard</h1>
      <p>Frontend is running via Docker 🎉</p>
      <p>API health: <a href={process.env.NEXT_PUBLIC_API_URL + '/health'} target="_blank">check</a></p>
    </div>
  );
}
