const { body, param } = require('express-validator');
const UserRepository = require('./user.repository');
const asyncHandler = require('../../shared/utils/asyncHandler');
const { sendSuccess } = require('../../shared/utils/response');
const { NotFoundError } = require('../../shared/utils/errors');

const updateProfileValidators = [
  body('name').optional().trim().isLength({ min: 2, max: 50 }),
  body('bio').optional().isLength({ max: 200 }),
  body('avatar').optional().isURL(),
];

const getProfile = asyncHandler(async (req, res) => {
  sendSuccess(res, { user: req.user });
});

const getUserById = asyncHandler(async (req, res) => {
  const user = await UserRepository.findById(req.params.userId);
  if (!user) throw new NotFoundError('User');
  sendSuccess(res, { user });
});

const updateProfile = asyncHandler(async (req, res) => {
  const { name, bio, avatar } = req.body;
  const allowed = {};
  if (name !== undefined) allowed.name = name;
  if (bio !== undefined) allowed.bio = bio;
  if (avatar !== undefined) allowed.avatar = avatar;

  const user = await UserRepository.updateById(req.user._id, allowed);
  sendSuccess(res, { user }, 'Profile updated');
});

const searchUsers = asyncHandler(async (req, res) => {
  const { q } = req.query;
  if (!q || q.trim().length < 2) {
    return sendSuccess(res, { users: [] });
  }
  const users = await UserRepository.searchByName(q.trim(), req.user._id);
  sendSuccess(res, { users });
});

module.exports = { getProfile, getUserById, updateProfile, searchUsers, updateProfileValidators };
