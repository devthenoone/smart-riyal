#!/bin/bash

echo "🇶🇦 Qatar Budget AI — Setup Script"
echo "===================================="

# Backend
echo ""
echo "📦 Setting up Python backend..."
cd backend
python3 -m venv venv
source venv/bin/activate
pip install -q -r requirements.txt
echo "✅ Backend ready"

# Frontend
echo ""
echo "📦 Installing frontend dependencies..."
cd ../frontend
npm install --silent
echo "✅ Frontend ready"

cd ..
echo ""
echo "🚀 Setup complete!"
echo ""
echo "To start the app, run: ./start.sh"
echo "Or manually:"
echo "  Terminal 1: cd backend && source venv/bin/activate && uvicorn main:app --reload"
echo "  Terminal 2: cd frontend && npm run dev"
