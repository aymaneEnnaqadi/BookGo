package com.bookgo.service;

import org.springframework.core.io.Resource;

/** Keeps the cover files. The database only knows their names. */
public interface ICoverStorage {

	/** Checks the image, redraws it and returns the name of the new file. */
	String store(byte[] image);

	Resource load(String name);

	void delete(String name);

}
