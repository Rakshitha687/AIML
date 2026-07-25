// Capture keystroke dynamics and send to backend
(function () {
  const loginForm = document.getElementById('login-form');
  const registerForm = document.getElementById('register-form');
  const loginStatus = document.getElementById('login-status');
  const registerStatus = document.getElementById('register-status');

  // Toggle register section visibility
  const toggleBtn = document.getElementById('toggle-register');
  const registerSection = document.getElementById('register-section');
  const loginSection = document.getElementById('login-section');
  if (toggleBtn && registerSection) {
    toggleBtn.addEventListener('click', () => {
      const isHidden = registerSection.style.display === 'none' || registerSection.style.display === '';
      if (isHidden) {
        registerSection.style.display = 'block';
        if (loginSection) loginSection.style.display = 'none';
        toggleBtn.textContent = 'Back to login';
        if (registerForm) registerForm.reset();
      } else {
        registerSection.style.display = 'none';
        if (loginSection) loginSection.style.display = 'block';
        toggleBtn.textContent = 'New user? Register';
        if (loginForm) loginForm.reset();
      }
    });
  }

  // Login form capture
  if (loginForm && loginStatus) {
    const events = [];
    let sessionStart = null;
    const record = (type) => (e) => {
      if (!sessionStart) sessionStart = performance.now();
      events.push({
        type,
        key: e.key,
        code: e.code,
        timestamp: performance.now() - sessionStart,
      });
    };

    // Capture keystrokes only from the password input to avoid
    // mixing username + password timings which skews features.
    const loginPwdField = loginForm.querySelector('input[name="password"]');
    if (loginPwdField) {
      loginPwdField.addEventListener('keydown', record('keydown'));
      loginPwdField.addEventListener('keyup', record('keyup'));
    } else {
      // Fallback: if not found, keep previous behavior
      loginForm.addEventListener('keydown', record('keydown'));
      loginForm.addEventListener('keyup', record('keyup'));
    }
    loginForm.addEventListener('submit', async (e) => {
      e.preventDefault();
      loginStatus.textContent = 'Working...';
      const formData = new FormData(loginForm);
      const payload = {
        username: formData.get('username'),
        password: formData.get('password'),
        keystrokes: events,
      };
      try {
        const res = await fetch('/api/login', {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify(payload),
        });
        const data = await res.json();
        loginStatus.textContent = data.message || 'Done';
        loginStatus.style.color = res.ok ? 'green' : 'red';
        if (res.ok) {
          window.location.href = '/dashboard';
        }
      } catch (err) {
        loginStatus.textContent = 'Network error';
        loginStatus.style.color = 'red';
      }
      events.length = 0;
      sessionStart = null;
    });
  }

  // Register form capture (dual password fields)
  if (registerForm && registerStatus) {
    const passwordEvents = [];
    const confirmEvents = [];
    let pwdStart = null;
    let confStart = null;
    const pwdField = document.getElementById('reg-password');
    const confField = document.getElementById('reg-confirm');
    if (pwdField) {
      pwdField.addEventListener('keydown', (e) => {
        if (!pwdStart) pwdStart = performance.now();
        passwordEvents.push({
          type: 'keydown',
          key: e.key,
          code: e.code,
          timestamp: performance.now() - pwdStart,
        });
      });
      pwdField.addEventListener('keyup', (e) => {
        if (!pwdStart) pwdStart = performance.now();
        passwordEvents.push({
          type: 'keyup',
          key: e.key,
          code: e.code,
          timestamp: performance.now() - pwdStart,
        });
      });
    }
    if (confField) {
      confField.addEventListener('keydown', (e) => {
        if (!confStart) confStart = performance.now();
        confirmEvents.push({
          type: 'keydown',
          key: e.key,
          code: e.code,
          timestamp: performance.now() - confStart,
        });
      });
      confField.addEventListener('keyup', (e) => {
        if (!confStart) confStart = performance.now();
        confirmEvents.push({
          type: 'keyup',
          key: e.key,
          code: e.code,
          timestamp: performance.now() - confStart,
        });
      });
    }
    registerForm.addEventListener('submit', async (e) => {
      e.preventDefault();
      registerStatus.textContent = 'Working...';
      const formData = new FormData(registerForm);
      const pwd = formData.get('password');
      const conf = formData.get('confirmPassword');
      // Client-side strength check
      const letters = typeof pwd === 'string' ? (pwd.match(/[A-Za-z]/g) || []).length : 0;
      const digits = typeof pwd === 'string' ? (pwd.match(/[0-9]/g) || []).length : 0;
      const specials = typeof pwd === 'string' ? (pwd.match(/[!@#$%^&*()_\-+=\[\]{}|\\:;"'<>.,?\/~`]/g) || []).length : 0;
      if (letters < 3 || digits < 3 || specials < 1) {
        registerStatus.textContent = 'Password is weak';
        registerStatus.style.color = 'red';
        const cond = document.getElementById('password-conditions');
        if (cond) cond.style.color = 'red';
        return;
      }
      if (pwd !== conf) {
        registerStatus.textContent = 'Passwords do not match';
        registerStatus.style.color = 'red';
        return;
      }
      const payload = {
        username: formData.get('username'),
        password: pwd,
        passwordSamples: [passwordEvents, confirmEvents],
      };
      try {
        const res = await fetch('/api/register', {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify(payload),
        });
        const data = await res.json();
        registerStatus.textContent = (data.message === 'Password is weak' && data.conditions)
          ? `${data.message}. ${data.conditions}`
          : (data.message || 'Done');
        registerStatus.style.color = res.ok ? 'green' : 'red';
        if (res.ok) {
          // After successful registration, take the user to the dashboard
          window.location.href = '/dashboard';
        }
      } catch (err) {
        registerStatus.textContent = 'Network error';
        registerStatus.style.color = 'red';
      }
      passwordEvents.length = 0;
      confirmEvents.length = 0;
      pwdStart = null;
      confStart = null;
    });
  }
})();
