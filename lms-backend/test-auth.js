async function test() {
  const loginRes = await fetch('http://localhost:3000/api/v1/employee/login', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ email: 'nanny199505@gmail.com', password: 'password123' })
  });
  const loginData = await loginRes.json();
  console.log(loginData);
}
test().catch(console.error);
