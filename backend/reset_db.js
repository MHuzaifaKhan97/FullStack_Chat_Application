/**
 * reset_db.js  –  drop all collections in the chatapp database
 * Run with:  node reset_db.js
 */
require('dotenv').config();
const mongoose = require('mongoose');

const MONGODB_URI = process.env.MONGODB_URI || 'mongodb://localhost:27017/chatapp';

async function reset() {
  try {
    console.log('Connecting to MongoDB…');
    await mongoose.connect(MONGODB_URI);
    console.log('Connected. Dropping all collections…');

    const db = mongoose.connection.db;
    const collections = await db.listCollections().toArray();

    if (collections.length === 0) {
      console.log('No collections found – database is already empty.');
    } else {
      for (const col of collections) {
        await db.collection(col.name).drop();
        console.log(`  ✓ Dropped: ${col.name}`);
      }
      console.log('\nAll collections dropped. Database reset complete.');
    }
  } catch (err) {
    console.error('Reset failed:', err.message);
    process.exit(1);
  } finally {
    await mongoose.disconnect();
  }
}

reset();
