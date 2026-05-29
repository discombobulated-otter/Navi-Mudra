async function test() {
    try {
        const login = await fetch('http://localhost:3000/api/v1/auth/admin/login', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ email: 'secre3110@gmail.com', password: 'Password@123' })
        });
        const loginData = await login.json();
        const token = loginData.data.accessToken;
        const res = await fetch('http://localhost:3000/api/v1/officer/kyc', {
            headers: { Authorization: `Bearer ${token}` }
        });
        const resData = await res.json();
        console.log(JSON.stringify(resData.data.slice(0, 1), null, 2));
    } catch(e) {
        console.error(e);
    }
}
test();
