const key = 'FlutterSecureStorage';
const storageKey = `${key}.mph.jwt.token`;
const token = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiIyIiwicm9sZSI6Im5laWdoYm9yIiwicnV0IjoiMTIuMzQ1LjY3OC01IiwidmVjaW5vX2lkIjoiUEgtMjAyNi00NTgyMSIsImlhdCI6MTc4NjExNzk3MSwiZXhwIjoxNzg2MTYxMTcxfQ.Eg01BzUqLDQrksmPR_0YEybVc9N0lf5P7Wm8intlDoU';
localStorage.setItem(storageKey, token);
localStorage.setItem(key, 'manual-test-key');
return {keys: Object.keys(localStorage), value: localStorage.getItem(storageKey)};
