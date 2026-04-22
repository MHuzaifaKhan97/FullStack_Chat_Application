const User = require('./user.model');

class UserRepository {
  findById(id, selectPassword = false) {
    const q = User.findById(id);
    if (selectPassword) q.select('+password');
    return q.lean();
  }

  findByEmail(email, selectPassword = false) {
    const q = User.findOne({ email: email.toLowerCase() });
    if (selectPassword) q.select('+password');
    return q.exec();
  }

  findByPhone(phone, selectPassword = false) {
    const q = User.findOne({ phone });
    if (selectPassword) q.select('+password');
    return q.exec();
  }

  findByEmailOrPhone(identifier, selectPassword = false) {
    const isEmail = identifier.includes('@');
    return isEmail
      ? this.findByEmail(identifier, selectPassword)
      : this.findByPhone(identifier, selectPassword);
  }

  create(data) {
    const user = new User(data);
    return user.save();
  }

  updateById(id, update) {
    return User.findByIdAndUpdate(id, update, { new: true, runValidators: true }).lean();
  }

  setOnlineStatus(id, isOnline) {
    const update = isOnline
      ? { isOnline: true }
      : { isOnline: false, lastSeen: new Date() };
    return User.findByIdAndUpdate(id, update, { new: true }).lean();
  }

  searchByName(query, excludeUserId = null, limit = 20) {
    // Use case-insensitive regex for partial/prefix matching (e.g. "Mas" → "Mashat")
    const regex = new RegExp(query.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'), 'i');
    const filter = {
      $or: [
        { name: { $regex: regex } },
        { email: { $regex: regex } },
      ],
      isActive: true,
    };
    if (excludeUserId) filter._id = { $ne: excludeUserId };
    return User.find(filter)
      .sort({ name: 1 })
      .limit(limit)
      .lean();
  }

  existsByEmail(email) {
    return User.exists({ email: email.toLowerCase() });
  }

  existsByPhone(phone) {
    return User.exists({ phone });
  }
}

module.exports = new UserRepository();
