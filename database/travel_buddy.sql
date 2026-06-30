-- phpMyAdmin SQL Dump
-- version 5.2.1
-- https://www.phpmyadmin.net/
--
-- Host: 127.0.0.1
-- Generation Time: Jun 30, 2026 at 11:58 AM
-- Server version: 10.4.32-MariaDB
-- PHP Version: 8.2.12

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `travel_buddy`
--

-- --------------------------------------------------------

--
-- Table structure for table `cache`
--

CREATE TABLE `cache` (
  `key` varchar(255) NOT NULL,
  `value` mediumtext NOT NULL,
  `expiration` bigint(20) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `cache_locks`
--

CREATE TABLE `cache_locks` (
  `key` varchar(255) NOT NULL,
  `owner` varchar(255) NOT NULL,
  `expiration` bigint(20) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `expenses`
--

CREATE TABLE `expenses` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `trip_id` bigint(20) UNSIGNED NOT NULL,
  `paid_by` bigint(20) UNSIGNED NOT NULL,
  `expense_name` varchar(255) NOT NULL,
  `amount` decimal(10,2) NOT NULL,
  `category` varchar(255) NOT NULL,
  `split_type` varchar(255) NOT NULL DEFAULT 'Equal',
  `notes` text DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `expenses`
--

INSERT INTO `expenses` (`id`, `trip_id`, `paid_by`, `expense_name`, `amount`, `category`, `split_type`, `notes`, `created_at`, `updated_at`) VALUES
(1, 1, 1, 'Bali Hotel', 500.00, 'Lodging', 'Equal', NULL, '2026-06-14 04:28:22', '2026-06-14 04:28:22'),
(2, 1, 1, 'bakso', 10.00, 'Food', 'Equal', NULL, '2026-06-14 05:18:42', '2026-06-14 05:18:42'),
(3, 3, 1, 'Nasi Lemak', 20.00, 'Food', 'Equal', NULL, '2026-06-14 05:24:30', '2026-06-14 05:24:30'),
(4, 3, 3, 'Teh Tarik', 23.00, 'Food', 'Equal', NULL, '2026-06-14 05:24:54', '2026-06-14 05:24:54'),
(5, 1, 1, 'labuan bajo', 45.00, 'Activities', 'Equal', NULL, '2026-06-14 05:54:58', '2026-06-14 05:54:58');

-- --------------------------------------------------------

--
-- Table structure for table `expense_splits`
--

CREATE TABLE `expense_splits` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `expense_id` bigint(20) UNSIGNED NOT NULL,
  `user_id` bigint(20) UNSIGNED NOT NULL,
  `amount_owed` decimal(10,2) NOT NULL,
  `is_settled` tinyint(1) NOT NULL DEFAULT 0,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `expense_splits`
--

INSERT INTO `expense_splits` (`id`, `expense_id`, `user_id`, `amount_owed`, `is_settled`, `created_at`, `updated_at`) VALUES
(1, 1, 1, 125.00, 0, '2026-06-14 04:28:23', '2026-06-14 04:28:23'),
(2, 2, 1, 2.50, 0, '2026-06-14 05:18:42', '2026-06-14 05:18:42'),
(3, 3, 1, 5.00, 0, '2026-06-14 05:24:30', '2026-06-14 05:24:30'),
(4, 4, 3, 5.75, 0, '2026-06-14 05:24:54', '2026-06-14 05:24:54'),
(5, 5, 1, 11.25, 0, '2026-06-14 05:54:58', '2026-06-14 05:54:58');

-- --------------------------------------------------------

--
-- Table structure for table `failed_jobs`
--

CREATE TABLE `failed_jobs` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `uuid` varchar(255) NOT NULL,
  `connection` varchar(255) NOT NULL,
  `queue` varchar(255) NOT NULL,
  `payload` longtext NOT NULL,
  `exception` longtext NOT NULL,
  `failed_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `jobs`
--

CREATE TABLE `jobs` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `queue` varchar(255) NOT NULL,
  `payload` longtext NOT NULL,
  `attempts` smallint(5) UNSIGNED NOT NULL,
  `reserved_at` int(10) UNSIGNED DEFAULT NULL,
  `available_at` int(10) UNSIGNED NOT NULL,
  `created_at` int(10) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `job_batches`
--

CREATE TABLE `job_batches` (
  `id` varchar(255) NOT NULL,
  `name` varchar(255) NOT NULL,
  `total_jobs` int(11) NOT NULL,
  `pending_jobs` int(11) NOT NULL,
  `failed_jobs` int(11) NOT NULL,
  `failed_job_ids` longtext NOT NULL,
  `options` mediumtext DEFAULT NULL,
  `cancelled_at` int(11) DEFAULT NULL,
  `created_at` int(11) NOT NULL,
  `finished_at` int(11) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `migrations`
--

CREATE TABLE `migrations` (
  `id` int(10) UNSIGNED NOT NULL,
  `migration` varchar(255) NOT NULL,
  `batch` int(11) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `migrations`
--

INSERT INTO `migrations` (`id`, `migration`, `batch`) VALUES
(1, '0001_01_01_000000_create_users_table', 1),
(2, '0001_01_01_000001_create_cache_table', 1),
(3, '0001_01_01_000002_create_jobs_table', 1),
(4, '2026_06_14_114949_create_trips_table', 1),
(5, '2026_06_14_115031_create_expenses_table', 1),
(6, '2026_06_14_115032_create_expense_splits_table', 1);

-- --------------------------------------------------------

--
-- Table structure for table `password_reset_tokens`
--

CREATE TABLE `password_reset_tokens` (
  `email` varchar(255) NOT NULL,
  `token` varchar(255) NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `sessions`
--

CREATE TABLE `sessions` (
  `id` varchar(255) NOT NULL,
  `user_id` bigint(20) UNSIGNED DEFAULT NULL,
  `ip_address` varchar(45) DEFAULT NULL,
  `user_agent` text DEFAULT NULL,
  `payload` longtext NOT NULL,
  `last_activity` int(11) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `sessions`
--

INSERT INTO `sessions` (`id`, `user_id`, `ip_address`, `user_agent`, `payload`, `last_activity`) VALUES
('8erZB304L75oJJugCXzbvFe0ytwo6ZeiLfs8gAkM', NULL, '127.0.0.1', 'PostmanRuntime/7.54.0', 'eyJfdG9rZW4iOiJOeXlES2NZaVhsTDhCRlFFWldoU3NJejg4dFRva2ZIZ0lKSDJJZmRQIiwiX2ZsYXNoIjp7Im9sZCI6W10sIm5ldyI6W119fQ==', 1781440103),
('BsObGdH8NoAROghDIH2eNGnpNjKRhqpsLdSsjWRY', NULL, '127.0.0.1', 'Dart/3.12 (dart:io)', 'eyJfdG9rZW4iOiJERlhVSWlwUER0cWdQcnI0S2g4Zk9FOFN2RlNvcnl3b2g4dmtMZXpxIiwiX3ByZXZpb3VzIjp7InVybCI6Imh0dHA6XC9cLzEwLjAuMi4yOjgwMDBcL2FwaVwvZXhwZW5zZXMiLCJyb3V0ZSI6bnVsbH0sIl9mbGFzaCI6eyJvbGQiOltdLCJuZXciOltdfX0=', 1781441865),
('Czks40YYiNXH0NoLCfOSSVpT22jvAcqTf4Jf4fPR', NULL, '127.0.0.1', 'Dart/3.12 (dart:io)', 'eyJfdG9rZW4iOiJSaVhsZEJOSlJRckViSkRyUWQ2emRrSld4OFdWbjVIQWVPcDJlREl5IiwiX3ByZXZpb3VzIjp7InVybCI6Imh0dHA6XC9cLzEwLjAuMi4yOjgwMDBcL2FwaVwvZXhwZW5zZXMiLCJyb3V0ZSI6bnVsbH0sIl9mbGFzaCI6eyJvbGQiOltdLCJuZXciOltdfX0=', 1781445299),
('FdIkLByFmjvupBGMMhqhmeQlLG60cwos19SPkvQ2', NULL, '127.0.0.1', 'Dart/3.12 (dart:io)', 'eyJfdG9rZW4iOiJmSVVwWWFjUVFla1B5NzhrY3UxR0Z5NXgxTktlZUJhZ1A5MWN6VHM0IiwiX2ZsYXNoIjp7Im9sZCI6W10sIm5ldyI6W119fQ==', 1781443494),
('FeCegEDarwp1Xn1pctpOEoXXJG3aiL1OkCarfusw', NULL, '127.0.0.1', 'Dart/3.12 (dart:io)', 'eyJfdG9rZW4iOiJaYWpZRjl5UTlGN3c2Mms3bXY4UnJacG9KRTVPT0M1RnUxSXRmSENHIiwiX2ZsYXNoIjp7Im9sZCI6W10sIm5ldyI6W119fQ==', 1781443122),
('GjtRBenVNbBxmdD1eNvLaan2hIm2g6z7IDKxusH5', NULL, '127.0.0.1', 'Dart/3.12 (dart:io)', 'eyJfdG9rZW4iOiJPOUswdldhWUxoOVFheVVUYk9rcm9ZWW9raTZyUlRVUHViVUhRTWVCIiwiX2ZsYXNoIjp7Im9sZCI6W10sIm5ldyI6W119fQ==', 1781443022),
('hSGjtie2Umu7jICl7EObzqxyBee9ylHQa6rDMUDN', NULL, '127.0.0.1', 'Dart/3.12 (dart:io)', 'eyJfdG9rZW4iOiJoZ1c0QnpBaUV2WTdTdFpEQlo5QlBXTHNxTDBNSXF6RTR4V1JKaFl3IiwiX3ByZXZpb3VzIjp7InVybCI6Imh0dHA6XC9cLzEwLjAuMi4yOjgwMDBcL2FwaVwvZXhwZW5zZXMiLCJyb3V0ZSI6bnVsbH0sIl9mbGFzaCI6eyJvbGQiOltdLCJuZXciOltdfX0=', 1781443122),
('IgECGBHinKk89Ce79M2u1pNdPbD9vqTX9RCqHnpJ', NULL, '127.0.0.1', 'Dart/3.12 (dart:io)', 'eyJfdG9rZW4iOiJab3dnMHhwV0ZmdXVQRFVXMVZpblRZQ2FCd2YxV3BTNGVhM2VBaWl4IiwiX3ByZXZpb3VzIjp7InVybCI6Imh0dHA6XC9cLzEwLjAuMi4yOjgwMDBcL2FwaVwvZXhwZW5zZXMiLCJyb3V0ZSI6bnVsbH0sIl9mbGFzaCI6eyJvbGQiOltdLCJuZXciOltdfX0=', 1781442602),
('jOzi7rmN9TIpXln0kTAGJFlW6ThKdtLKpoznDfJA', NULL, '127.0.0.1', 'Dart/3.12 (dart:io)', 'eyJfdG9rZW4iOiJRY2w5VHlsN3dlT0dRYzhjNlZBOFFyMHpZb1B4eGM5V3VyNExJQzVYIiwiX3ByZXZpb3VzIjp7InVybCI6Imh0dHA6XC9cLzEwLjAuMi4yOjgwMDBcL2FwaVwvZXhwZW5zZXMiLCJyb3V0ZSI6bnVsbH0sIl9mbGFzaCI6eyJvbGQiOltdLCJuZXciOltdfX0=', 1781443494),
('LJViN0SOVpPXrp4in2RwjB3D2S3u389xs8kTlh4c', NULL, '127.0.0.1', 'Dart/3.12 (dart:io)', 'eyJfdG9rZW4iOiJETEZMNnV6SlVqMUhCbWI0WmF4cmlGNDVKOHB5ZlFsOGpkem5waW9BIiwiX2ZsYXNoIjp7Im9sZCI6W10sIm5ldyI6W119fQ==', 1781441918),
('LuX8fdHOJyd3b7wObAfQHqNDf7fDEkzsIruc5szA', NULL, '127.0.0.1', 'Dart/3.12 (dart:io)', 'eyJfdG9rZW4iOiJGUFBJNHNNVjNWbFFPdzlzWUpxQjVEOE1jRnJkUVdNYUl4aEJnaGNBIiwiX3ByZXZpb3VzIjp7InVybCI6Imh0dHA6XC9cLzEwLjAuMi4yOjgwMDBcL2FwaVwvZXhwZW5zZXMiLCJyb3V0ZSI6bnVsbH0sIl9mbGFzaCI6eyJvbGQiOltdLCJuZXciOltdfX0=', 1781443471),
('mZIKRMtzeIJgCqxuCikIScbISsr1mFdBOPQ3rfGE', NULL, '127.0.0.1', 'Dart/3.12 (dart:io)', 'eyJfdG9rZW4iOiJMRXdwZUxoUzFnV01IMVA5MFRiUk52eUNZMmNqUWE4dHhTcGJMb2t2IiwiX2ZsYXNoIjp7Im9sZCI6W10sIm5ldyI6W119fQ==', 1781445299),
('Nu1C2T8Uklq9DFkdF7Neofmln1uagfFsGDDM5wyu', NULL, '127.0.0.1', 'Dart/3.12 (dart:io)', 'eyJfdG9rZW4iOiJBV3BwUjRJYXJFSnVaSElVWWQxbXQxaU1aTnNSSElTNEhpeVVzcjhOIiwiX2ZsYXNoIjp7Im9sZCI6W10sIm5ldyI6W119fQ==', 1781441998),
('P4ZdMDSjguUoeXZD8cATWWoFUUnbo3w3PMNXe0OE', NULL, '127.0.0.1', 'Dart/3.12 (dart:io)', 'eyJfdG9rZW4iOiJEOE5ZZW1lSUZTRklaTEFhTWFZZ21KcmlrcDZjMVlQQ2czMzdxbk1TIiwiX2ZsYXNoIjp7Im9sZCI6W10sIm5ldyI6W119fQ==', 1781443470),
('qiI4uYlQw3UOtOoycsUertlTxCmDieirB4jZ7FSi', NULL, '127.0.0.1', 'Dart/3.12 (dart:io)', 'eyJfdG9rZW4iOiJnNlJpbVdrOUpOcEtEMFRBSkp4UzExT2o0TDAwVW5qWFRHRnFzTVhlIiwiX3ByZXZpb3VzIjp7InVybCI6Imh0dHA6XC9cLzEwLjAuMi4yOjgwMDBcL2FwaVwvZXhwZW5zZXMiLCJyb3V0ZSI6bnVsbH0sIl9mbGFzaCI6eyJvbGQiOltdLCJuZXciOltdfX0=', 1781444229),
('v3TALtjFCLbLq2V3jQcHm56S1f27K60P829QUAJD', NULL, '127.0.0.1', 'Dart/3.12 (dart:io)', 'eyJfdG9rZW4iOiJhTThybkd3RVRTbUJCQVlMSDgzclFHS1JwWWNrSkNUNnU4bDYzWHRrIiwiX3ByZXZpb3VzIjp7InVybCI6Imh0dHA6XC9cLzEwLjAuMi4yOjgwMDBcL2FwaVwvZXhwZW5zZXMiLCJyb3V0ZSI6bnVsbH0sIl9mbGFzaCI6eyJvbGQiOltdLCJuZXciOltdfX0=', 1781442944),
('V6uD4EGx1swqOJiXSOBuBuvhcE49EX0cQLJZB4lr', NULL, '127.0.0.1', 'Dart/3.12 (dart:io)', 'eyJfdG9rZW4iOiJZSzlNMEkwUk9YdXFFOHFadUJKenpFelN1MEx0dWtDQkx3cVhhYmVWIiwiX2ZsYXNoIjp7Im9sZCI6W10sIm5ldyI6W119fQ==', 1781442649),
('yzCbC2kTyjfABypbGsKFxHb2xJzOteacd2oaN6ag', NULL, '127.0.0.1', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/149.0.0.0 Safari/537.36', 'eyJfdG9rZW4iOiJoeXMwZ2FTNjhsTTRTMWQ5Y3Vub1Yyem5qSURFMVM3RFJHd3J1WnRQIiwiX3ByZXZpb3VzIjp7InVybCI6Imh0dHA6XC9cLzEyNy4wLjAuMTo4MDAwXC9hcGlcL2V4cGVuc2VzIiwicm91dGUiOm51bGx9LCJfZmxhc2giOnsib2xkIjpbXSwibmV3IjpbXX19', 1781440130);

-- --------------------------------------------------------

--
-- Table structure for table `trips`
--

CREATE TABLE `trips` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `creator_id` bigint(20) UNSIGNED NOT NULL,
  `trip_name` varchar(255) NOT NULL,
  `destination` varchar(255) NOT NULL,
  `start_date` date DEFAULT NULL,
  `end_date` date DEFAULT NULL,
  `budget` decimal(10,2) NOT NULL DEFAULT 0.00,
  `description` text DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `trips`
--

INSERT INTO `trips` (`id`, `creator_id`, `trip_name`, `destination`, `start_date`, `end_date`, `budget`, `description`, `created_at`, `updated_at`) VALUES
(1, 1, 'Bali Getaway', 'Indonesia', NULL, NULL, 6000.00, NULL, '2026-06-14 04:27:48', '2026-06-14 04:27:48'),
(2, 1, 'China Discovery', 'China', NULL, NULL, 6000.00, NULL, '2026-06-14 04:27:48', '2026-06-14 04:27:48'),
(3, 1, 'Malaysia Escape', 'Malaysia', NULL, NULL, 6000.00, NULL, '2026-06-14 04:27:48', '2026-06-14 04:27:48');

-- --------------------------------------------------------

--
-- Table structure for table `users`
--

CREATE TABLE `users` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `name` varchar(255) NOT NULL,
  `email` varchar(255) NOT NULL,
  `email_verified_at` timestamp NULL DEFAULT NULL,
  `password` varchar(255) NOT NULL,
  `remember_token` varchar(100) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `users`
--

INSERT INTO `users` (`id`, `name`, `email`, `email_verified_at`, `password`, `remember_token`, `created_at`, `updated_at`) VALUES
(1, 'Maya', 'maya@example.com', NULL, '$2y$12$j5ObiZYJlInTCieEKz4bvugM5ajwlGMS1c.vioMWLt9siKLC30sMW', NULL, '2026-06-14 04:16:54', '2026-06-14 04:16:54'),
(3, 'Liam', 'liam@example.com', NULL, '$2y$12$ZWHwu6U9qbmLarNy0PTRxOMLHFbkgMl3bPpx3sNOIwF/puBBd5rjK', NULL, '2026-06-14 05:22:37', '2026-06-14 05:22:37'),
(4, 'Sofia', 'sofia@example.com', NULL, '$2y$12$MEV9khGqOj3i4GRECiLNvur1oq63e.XFgljzd7/f02GL/7bB0qwwG', NULL, '2026-06-14 05:22:37', '2026-06-14 05:22:37'),
(5, 'Noah', 'noah@example.com', NULL, '$2y$12$mJS6x1AlpzPux2PyLowziegc2Edf2axCrdOu10lGW8XalmXfjBt42', NULL, '2026-06-14 05:22:39', '2026-06-14 05:22:39');

--
-- Indexes for dumped tables
--

--
-- Indexes for table `cache`
--
ALTER TABLE `cache`
  ADD PRIMARY KEY (`key`),
  ADD KEY `cache_expiration_index` (`expiration`);

--
-- Indexes for table `cache_locks`
--
ALTER TABLE `cache_locks`
  ADD PRIMARY KEY (`key`),
  ADD KEY `cache_locks_expiration_index` (`expiration`);

--
-- Indexes for table `expenses`
--
ALTER TABLE `expenses`
  ADD PRIMARY KEY (`id`),
  ADD KEY `expenses_trip_id_foreign` (`trip_id`),
  ADD KEY `expenses_paid_by_foreign` (`paid_by`);

--
-- Indexes for table `expense_splits`
--
ALTER TABLE `expense_splits`
  ADD PRIMARY KEY (`id`),
  ADD KEY `expense_splits_expense_id_foreign` (`expense_id`),
  ADD KEY `expense_splits_user_id_foreign` (`user_id`);

--
-- Indexes for table `failed_jobs`
--
ALTER TABLE `failed_jobs`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `failed_jobs_uuid_unique` (`uuid`),
  ADD KEY `failed_jobs_connection_queue_failed_at_index` (`connection`,`queue`,`failed_at`);

--
-- Indexes for table `jobs`
--
ALTER TABLE `jobs`
  ADD PRIMARY KEY (`id`),
  ADD KEY `jobs_queue_index` (`queue`);

--
-- Indexes for table `job_batches`
--
ALTER TABLE `job_batches`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `migrations`
--
ALTER TABLE `migrations`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `password_reset_tokens`
--
ALTER TABLE `password_reset_tokens`
  ADD PRIMARY KEY (`email`);

--
-- Indexes for table `sessions`
--
ALTER TABLE `sessions`
  ADD PRIMARY KEY (`id`),
  ADD KEY `sessions_user_id_index` (`user_id`),
  ADD KEY `sessions_last_activity_index` (`last_activity`);

--
-- Indexes for table `trips`
--
ALTER TABLE `trips`
  ADD PRIMARY KEY (`id`),
  ADD KEY `trips_creator_id_foreign` (`creator_id`);

--
-- Indexes for table `users`
--
ALTER TABLE `users`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `users_email_unique` (`email`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `expenses`
--
ALTER TABLE `expenses`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=6;

--
-- AUTO_INCREMENT for table `expense_splits`
--
ALTER TABLE `expense_splits`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=6;

--
-- AUTO_INCREMENT for table `failed_jobs`
--
ALTER TABLE `failed_jobs`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `jobs`
--
ALTER TABLE `jobs`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `migrations`
--
ALTER TABLE `migrations`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=7;

--
-- AUTO_INCREMENT for table `trips`
--
ALTER TABLE `trips`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

--
-- AUTO_INCREMENT for table `users`
--
ALTER TABLE `users`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=6;

--
-- Constraints for dumped tables
--

--
-- Constraints for table `expenses`
--
ALTER TABLE `expenses`
  ADD CONSTRAINT `expenses_paid_by_foreign` FOREIGN KEY (`paid_by`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `expenses_trip_id_foreign` FOREIGN KEY (`trip_id`) REFERENCES `trips` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `expense_splits`
--
ALTER TABLE `expense_splits`
  ADD CONSTRAINT `expense_splits_expense_id_foreign` FOREIGN KEY (`expense_id`) REFERENCES `expenses` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `expense_splits_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `trips`
--
ALTER TABLE `trips`
  ADD CONSTRAINT `trips_creator_id_foreign` FOREIGN KEY (`creator_id`) REFERENCES `users` (`id`) ON DELETE CASCADE;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
